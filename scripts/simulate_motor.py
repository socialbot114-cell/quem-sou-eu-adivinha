#!/usr/bin/env python3
"""Simulador do motor de jogo (numpy) com as métricas do benchmark publicado (scripts/evaluate_gameplay.py).

Mede cada par (personagem, categoria), com o pool da categoria, como o benchmark de cada versão:
primeiro palpite certo, acerto final, perguntas, palpites e rejeições. Cenários: ideal, 10% de respostas
erradas, uma e duas contradições, "Não sei" (uma e 50%) e "Provavelmente".

Validação: com o preset 1.3.1 e o catálogo da 1.3.1 reproduz o BENCHMARK-1.3.1.md (ideal 99,6% / 9,09;
10% de erros 97,7% / 13,8): o acerto final com erros fica a 0,01 ponto do publicado e o primeiro palpite
com erros difere em cerca de 2 pontos (diferença de sementes entre as implementações). O modo Todos não
entra no benchmark oficial; use --todos para medi-lo.

Uso (catálogo da 1.4.0, política atual):
  python3 scripts/simulate_motor.py --preset 1.4.0 --json out.json
Uso (catálogo publicado na 1.3.1 com a política da 1.3.1):
  git show 88f1bba:iosApp/Resources/KnowledgeBase/knowledge.json > /tmp/k131.json
  git show 88f1bba:iosApp/Resources/KnowledgeBase/character-expansion.json > /tmp/e131.json
  python3 scripts/simulate_motor.py --knowledge /tmp/k131.json --expansion /tmp/e131.json --preset 1.3.1
"""
from __future__ import annotations

import argparse
import json
import os
import sys
import time
import zlib
from dataclasses import asdict, dataclass
from multiprocessing import get_context
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
KNOWLEDGE_DEFAULT = ROOT / "iosApp/Resources/KnowledgeBase/knowledge.json"
EXPANSION_DEFAULT = ROOT / "iosApp/Resources/KnowledgeBase/character-expansion.json"

EV = np.array([1.0, 0.85, 0.15, 0.0])  # yes, probablyYes, probablyNo, no (Answer.evidence em Models.swift)
INVERT = np.array([3, 2, 1, 0])
SCENARIOS = ("ideal", "random_10pct", "one_unknown", "one_contradiction", "two_contradictions",
             "unknown_50", "probably_answers")


@dataclass(frozen=True)
class Policy:
    """Constantes de GuessPolicy (GameEngine.swift). Os padrões são os da 1.4.0."""
    floor: float = 0.14              # likelihoodFloor
    base: int = 14                   # questionLimit
    per_reject: int = 3              # extraQuestionsPerRejectedGuess
    free_unknown: int = 2            # freeUnknownAnswers
    max_q: int = 30                  # maximumQuestionLimit
    ext_conf: float = 0.35           # extensionConfidence
    ext_cap: int = 30
    guess_conf: float = 0.60         # confidenceThreshold
    margin: float = 0.10             # marginThreshold
    min_answers: int = 4             # minimumAnswersBeforeGuess
    max_rejects: int = 8             # maximumRejectedGuesses
    selection: str = "mi"            # "mi" (ganho de informação, como o app); "emax" só para comparação
    cov_min: float = 0.6
    tie_window: float = 0.01
    gain_floor: float = 0.001


PRESETS = {
    "1.4.2": Policy(floor=0.14),
    "1.4.1": Policy(floor=0.16),
    "1.4.0": Policy(floor=0.14),
    "1.3.1": Policy(floor=0.18, ext_conf=0.50, guess_conf=0.55),
}


def load_catalog(knowledge: Path, expansion: Path) -> tuple[list[dict], list[dict]]:
    primary = json.loads(knowledge.read_text(encoding="utf-8"))
    extra = json.loads(expansion.read_text(encoding="utf-8")) if expansion.is_file() else {"people": [], "questions": []}
    return primary["people"] + extra["people"], primary["questions"] + extra["questions"]


def pool_questions(questions: list[dict], category: str) -> list[dict]:
    if category == "Animais":
        return [q for q in questions if category in q["categories"]]
    return [q for q in questions if "Todos" in q["categories"] or category in q["categories"]]


class Pool:
    """Matrizes de um pool: valores, cobertura e verossimilhança normalizada por pessoa (como likelihood)."""

    def __init__(self, people: list[dict], questions: list[dict], floor: float):
        self.people = people
        seen: set[str] = set()
        qs = []
        for q in questions:  # um atributo por pergunta; a primeira ocorrência vale, como no app
            if q["attribute"] not in seen:
                seen.add(q["attribute"])
                qs.append(q)
        self.attrs = [q["attribute"] for q in qs]
        Q, N = len(qs), len(people)
        V = np.full((Q, N), np.nan)
        for j, p in enumerate(people):
            for i, a in enumerate(self.attrs):
                v = p["attributes"].get(a)
                if v is not None:
                    V[i, j] = v
        self.V = V
        self.cov = ~np.isnan(V)
        U = np.where(self.cov, V, 0.5)
        raw = np.maximum(floor, 1.0 - np.abs(U[:, None, :] - EV[None, :, None]))
        self.L = raw / raw.sum(axis=1, keepdims=True)  # (Q, 4, N)
        self.N = N
        self.Q = Q


def answer_index(value: float) -> int | None:
    """0..3 = yes, probablyYes, probablyNo, no; None = 'Não sei' (valor ausente ou entre 0,375 e 0,625)."""
    if np.isnan(value) or 0.375 <= value <= 0.625:
        return None
    return int(np.argmin(np.abs(EV - value)))


def apply_noise(answer: int | None, scenario: str, informative_index: int, rng: np.random.Generator) -> int | None:
    if answer is None:
        return None
    if scenario == "one_unknown" and informative_index == 1:
        return None
    if scenario == "one_contradiction" and informative_index == 1:
        return int(INVERT[answer])
    if scenario == "two_contradictions" and informative_index <= 2:
        return int(INVERT[answer])
    if scenario == "unknown_50" and rng.random() < 0.50:
        return None
    if scenario == "random_10pct" and rng.random() < 0.10:
        return int(INVERT[answer])
    if scenario == "probably_answers":
        return 1 if answer in (0, 1) else 2
    return answer


def play(pool: Pool, target: int, policy: Policy, scenario: str, seed: int, trace: list | None = None) -> dict:
    """Uma partida com o fluxo do app: perguntar, palpitar (confiança e margem), rejeitar e continuar.

    `trace`, se informado, recebe ('Q', atributo, resposta) e ('G', índice do palpite) em ordem."""
    rng = np.random.default_rng(seed)
    noise_rng = np.random.default_rng(seed ^ 0x5DEECE66D)
    N = pool.N
    w = np.full(N, 1.0 / N)
    rejected = np.zeros(N, bool)
    asked = np.zeros(pool.Q, bool)
    state = {"rejects": 0, "unknown": 0}
    informative = 0
    qdone = 0
    guesses: list[int] = []

    def normalize() -> None:
        nonlocal w
        w = np.where(rejected, 0.0, w)
        total = w.sum()
        if total <= 0:
            active = ~rejected
            n_active = int(active.sum())
            w = np.where(active, 1.0 / max(n_active, 1), 0.0)
            return
        w = np.where(rejected, 0.0, w + 1e-9)
        w = w / w.sum()

    def leaders():
        if not (w > 0).any():
            return None, 0.0, 0.0
        first = int(np.argmax(w))
        conf = float(w[first])
        others = w.copy()
        others[first] = -1.0
        second_val = max(float(others.max()), 0.0)
        return first, conf, conf - second_val

    def limit() -> int:
        _, conf, _ = leaders()
        available = pool.Q
        if conf < policy.ext_conf:
            return max(0, min(policy.ext_cap, available))
        extended = policy.base + policy.per_reject * state["rejects"] + min(state["unknown"], policy.free_unknown)
        return max(0, min(policy.max_q, extended, available))

    def choose_question() -> int | None:
        open_idx = np.flatnonzero(~asked)
        if open_idx.size == 0:
            return None
        Wp = w > 0
        cov_w = (pool.cov[open_idx] * w[None, :]).sum(axis=1)
        keep = cov_w >= policy.cov_min
        if not keep.any():
            return None
        open_idx = open_idx[keep]
        cov_w = cov_w[keep]
        L = pool.L[open_idx][:, :, Wp]
        wn = w[Wp]
        wl = L * wn[None, None, :]
        if policy.selection == "mi":
            h0 = -(wn * np.log2(wn)).sum()
            P = wl.sum(axis=2)
            with np.errstate(divide="ignore", invalid="ignore"):
                A = np.where(wl > 0, wl * np.log2(np.where(wl > 0, wl, 1.0)), 0.0).sum(axis=(1, 2))
                B = np.where(P > 0, P * np.log2(np.where(P > 0, P, 1.0)), 0.0).sum(axis=1)
            score = np.maximum(0.0, h0 + A - B) * cov_w
            floor_ok = score > policy.gain_floor
            window = policy.tie_window
        else:  # emax: máximo esperado do líder depois da resposta
            score = wl.max(axis=2).sum(axis=1) * cov_w
            floor_ok = score > 0
            window = policy.tie_window * float(score[floor_ok].max()) if floor_ok.any() else 0.0
        if not floor_ok.any():
            return None
        best = score[floor_ok].max()
        candidates = open_idx[floor_ok & (score >= best - window)]
        q = int(candidates[rng.integers(len(candidates))])
        asked[q] = True
        return q

    cur_limit = limit()
    while True:
        question = choose_question() if qdone < cur_limit else None
        if question is not None:
            answer = answer_index(pool.V[question, target])
            if answer is not None:
                informative += 1
            answer = apply_noise(answer, scenario, informative, noise_rng)
            if trace is not None:
                trace.append(('Q', pool.attrs[question], answer))
            if answer is None:
                state["unknown"] += 1
            else:
                w = w * pool.L[question, answer, :]
                normalize()
            qdone += 1
            cur_limit = limit()
        first, conf, margin = leaders()
        should_guess = (
            question is None
            or qdone >= cur_limit
            or (qdone >= policy.min_answers and conf >= policy.guess_conf and margin >= policy.margin)
        )
        if not should_guess:
            continue
        if first is None:
            return {"first": False, "won": False, "questions": qdone, "guesses": len(guesses), "rejects": state["rejects"]}
        guesses.append(first)
        if trace is not None:
            trace.append(('G', first))
        if first == target:
            return {"first": guesses[0] == target, "won": True, "questions": qdone, "guesses": len(guesses),
                    "rejects": state["rejects"]}
        rejected[first] = True
        w[first] = 0.0
        normalize()
        state["rejects"] += 1
        cur_limit = limit()
        if state["rejects"] >= policy.max_rejects or not (w > 0).any():
            return {"first": guesses[0] == target, "won": False, "questions": qdone, "guesses": len(guesses),
                    "rejects": state["rejects"]}


# ---- execução em processos (uma categoria por tarefa; pools em cache por processo) -------------------

_G: dict = {}


def _init(people, questions, policy_dict):
    _G["people"] = people
    _G["questions"] = questions
    _G["policy"] = Policy(**policy_dict)
    _G["pools"] = {}


def _pool(category: str) -> Pool:
    if category not in _G["pools"]:
        if category == "Todos":  # _G já contém só o que o modo Todos usa (sem animais)
            people, qs = list(_G["people"]), list(_G["questions"])
        else:
            people = [p for p in _G["people"] if category in p["categories"]]
            qs = pool_questions(_G["questions"], category)
        _G["pools"][category] = Pool(people, qs, _G["policy"].floor)
    return _G["pools"][category]


def _task(args):
    category, target_ids, scenarios, seeds = args
    pool = _pool(category)
    index = {p["id"]: j for j, p in enumerate(pool.people)}
    out = []
    for pid in target_ids:
        for scenario in scenarios:
            for seed in seeds:
                game_seed = zlib.crc32(f"{category}|{pid}|{scenario}|{seed}".encode()) & 0x7FFFFFFF
                r = play(pool, index[pid], _G["policy"], scenario, game_seed)
                r.update({"id": pid, "category": category, "scenario": scenario, "seed": seed})
                out.append(r)
    return out


def run(policy: Policy, knowledge: Path, expansion: Path, scenarios=SCENARIOS, seeds=(42, 43, 44),
        processes: int | None = None, sample: int | None = None, todos: bool = False) -> dict:
    people, questions = load_catalog(knowledge, expansion)
    if todos:  # modo Todos: todas as pessoas que não são animais, com as perguntas que não são só de animais
        people = [p for p in people if "Animais" not in p["categories"]]
        questions = [q for q in questions if "Animais" not in q["categories"]]
        rng = np.random.default_rng(11)
        size = min(sample or len(people), len(people))
        targets = [people[i]["id"] for i in rng.choice(len(people), size=size, replace=False)]
        tasks = [("Todos", targets[i:i + 25], tuple(scenarios), tuple(seeds)) for i in range(0, len(targets), 25)]
    else:
        by_cat: dict[str, list[str]] = {}
        for p in people:
            for c in p["categories"]:
                if c != "Todos":
                    by_cat.setdefault(c, []).append(p["id"])
        rng = np.random.default_rng(7)
        tasks = []
        for category, ids in sorted(by_cat.items()):
            if sample and len(ids) > sample:
                ids = list(rng.choice(ids, size=sample, replace=False))
            for start in range(0, len(ids), 40):
                tasks.append((category, ids[start:start + 40], tuple(scenarios), tuple(seeds)))
    tasks.sort(key=lambda t: -len(t[1]))
    ctx = get_context("fork")
    with ctx.Pool(processes or os.cpu_count() or 1, initializer=_init,
                  initargs=(people, questions, asdict(policy))) as workers:
        chunks = workers.map(_task, tasks, chunksize=1)
    rows = [row for chunk in chunks for row in chunk]
    return summarize(rows)


def summarize(rows: list[dict]) -> dict:
    out = {}
    for scenario in sorted({r["scenario"] for r in rows}, key=SCENARIOS.index):
        items = [r for r in rows if r["scenario"] == scenario]
        q = np.array([r["questions"] for r in items], float)
        out[scenario] = {
            "jogos": len(items),
            "primeiro_palpite": round(float(np.mean([r["first"] for r in items])), 4),
            "acerto_final": round(float(np.mean([r["won"] for r in items])), 4),
            "perguntas": round(float(q.mean()), 2),
            "perguntas_p95": float(np.percentile(q, 95)),
            "palpites": round(float(np.mean([r["guesses"] for r in items])), 2),
            "rejeicoes": round(float(np.mean([r["rejects"] for r in items])), 3),
            "sem_acerto": int(sum(not r["won"] for r in items)),
        }
    return {"summary": out}


def show(label: str, summary: dict) -> None:
    for scenario, m in summary.items():
        print(f"{label} | {scenario:19s} 1º {m['primeiro_palpite'] * 100:6.2f}% final {m['acerto_final'] * 100:6.2f}% "
              f"perg {m['perguntas']:6.2f} (p95 {m['perguntas_p95']:.0f}) palp {m['palpites']:.2f} "
              f"jogos {m['jogos']}", flush=True)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--knowledge", type=Path, default=KNOWLEDGE_DEFAULT)
    parser.add_argument("--expansion", type=Path, default=EXPANSION_DEFAULT)
    parser.add_argument("--preset", choices=sorted(PRESETS), default="1.4.2", help="constantes de GuessPolicy")
    parser.add_argument("--scenarios", default=",".join(SCENARIOS), help="separados por vírgula")
    parser.add_argument("--seeds", default="42,43,44")
    parser.add_argument("--sample", type=int, default=None, help="pares por categoria (amostra fixa)")
    parser.add_argument("--processes", type=int, default=None)
    parser.add_argument("--todos", action="store_true", help="mede o modo Todos (sem Animais)")
    parser.add_argument("--json", type=Path, default=None, help="grava o resumo em JSON")
    args = parser.parse_args()
    scenarios = tuple(s for s in args.scenarios.split(",") if s)
    unknown = [s for s in scenarios if s not in SCENARIOS]
    if unknown:
        parser.error(f"cenários desconhecidos: {unknown}")
    seeds = tuple(int(s) for s in args.seeds.split(","))
    policy = PRESETS[args.preset]
    t0 = time.time()
    result = run(policy, args.knowledge, args.expansion, scenarios=scenarios, seeds=seeds,
                 processes=args.processes, sample=args.sample, todos=args.todos)
    label = f"{'Todos' if args.todos else 'categorias'} | preset {args.preset}"
    show(label, result["summary"])
    print(f"tempo: {time.time() - t0:.0f}s", file=sys.stderr)
    if args.json:
        args.json.write_text(json.dumps({"preset": args.preset, "policy": asdict(policy), **result},
                                        ensure_ascii=False, indent=1), encoding="utf-8")


if __name__ == "__main__":
    main()
