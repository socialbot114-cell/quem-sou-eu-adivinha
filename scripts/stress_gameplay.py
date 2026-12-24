#!/usr/bin/env python3
"""Teste de estresse do motor de jogo com respostas impossíveis ou ruidosas (2.4.0).

Para uma amostra fixa de personagens, cada um joga uma partida em cada cenário de
evaluate_gameplay.STRESS_SCENARIOS, na primeira categoria dele. O motor é o espelho Python de
GameEngine.swift; a fonte de verdade é o Swift (ver docs/roadmap-2.4.0/TESTES.md).

Critérios, valendo em toda partida:
- o motor não trava: o laço termina dentro de STRESS_MAX_STEPS e não há exceção;
- sempre há palpite ou fallback (candidatos esgotados): a partida nunca acaba em silêncio;
- nenhuma pergunta nem atributo se repete;
- a partida termina em até 30 perguntas (MAXIMUM_QUESTION_LIMIT).

Imprime uma tabela por cenário e sai com código 1 se algum critério for violado.

Uso:
  python3 scripts/stress_gameplay.py
  python3 scripts/stress_gameplay.py --sample 50 --json /tmp/stress.json
"""

from __future__ import annotations

import argparse
import json
import multiprocessing
import os
import random
import sys
import zlib
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import evaluate_gameplay as eg  # noqa: E402

DEFAULT_SAMPLE = 300
DEFAULT_SEED = 20260701
EXAMPLES_PER_VIOLATION = 5

_WORKER: dict = {}


def _init_worker(base: dict) -> None:
    _WORKER["base"] = base
    _WORKER["by_id"] = {person["id"]: person for person in base["people"]}


def sample_targets(base: dict, size: int, seed: int) -> list[tuple[str, str]]:
    """Pares (id do personagem, primeira categoria) sorteados com semente fixa."""
    people = [person for person in base["people"] if person["categories"]]
    chosen = random.Random(seed).sample(people, min(size, len(people)))
    return [(person["id"], person["categories"][0]) for person in chosen]


def run_one(job: tuple[str, str, str, int]) -> dict:
    scenario, target_id, category, seed = job
    try:
        base = _WORKER["base"]
        target = _WORKER["by_id"][target_id]
        people, questions = eg.pool_for(base, category)
        result = eg.simulate_stress_game(
            target,
            people,
            questions,
            scenario,
            seed,
            floor=eg.DEFAULT_LIKELIHOOD_FLOOR,
            guess_confidence=eg.DEFAULT_EARLY_GUESS_CONFIDENCE,
            margin_threshold=eg.DEFAULT_MARGIN_THRESHOLD,
        )
    except Exception as error:  # qualquer exceção do motor conta como violação
        return {"scenario": scenario, "target": target_id, "category": category, "error": f"{type(error).__name__}: {error}"}
    result["category"] = category
    return result


def violations(result: dict) -> list[str]:
    """Critérios violados por uma partida. Lista vazia quando a partida passa."""
    if "error" in result:
        return ["exceção"]
    if result["hung"]:
        return ["travou"]
    found = []
    if result["guesses"] == 0 and not result["fallback"]:
        found.append("sem palpite nem fallback")
    if result["repeatedQuestions"]:
        found.append("pergunta repetida")
    if result["questions"] > eg.MAXIMUM_QUESTION_LIMIT:
        found.append("mais de 30 perguntas")
    return found


def run(sample: int, seed: int, processes: int | None) -> list[dict]:
    base = eg.load_catalog()
    targets = sample_targets(base, sample, seed)
    jobs = []
    for scenario in eg.STRESS_SCENARIOS:
        for target_id, category in targets:
            game_seed = zlib.crc32(f"{scenario}|{category}|{target_id}".encode()) & 0x7FFFFFFF
            jobs.append((scenario, target_id, category, game_seed))
    context = multiprocessing.get_context("fork")
    with context.Pool(processes or os.cpu_count() or 1, initializer=_init_worker, initargs=(base,)) as pool:
        return pool.map(run_one, jobs, chunksize=4)


def summarize(results: list[dict]) -> list[dict]:
    rows = []
    for scenario in eg.STRESS_SCENARIOS:
        items = [result for result in results if result["scenario"] == scenario]
        played = [result for result in items if "error" not in result]
        counts = [result["questions"] for result in played]
        rows.append({
            "scenario": scenario,
            "games": len(items),
            "eventualAccuracy": round(sum(r["eventualHit"] for r in played) / max(len(played), 1), 4),
            "firstGuessAccuracy": round(sum(r["firstGuessHit"] for r in played) / max(len(played), 1), 4),
            "meanQuestions": round(sum(counts) / max(len(counts), 1), 2),
            "maxQuestions": max(counts, default=0),
            "fallback": sum(r.get("fallback", False) for r in played),
            "hung": sum(r.get("hung", False) for r in played),
            "repeated": sum(r.get("repeatedQuestions", False) for r in played),
            "over30": sum(r.get("questions", 0) > eg.MAXIMUM_QUESTION_LIMIT for r in played),
            "noAnswer": sum("sem palpite nem fallback" in violations(r) for r in played),
            "errors": sum("error" in r for r in items),
            "gamesWithViolation": sum(bool(violations(r)) for r in items),
        })
    return rows


def print_table(rows: list[dict]) -> None:
    header = (
        f"{'cenário':<14}{'partidas':>9}{'acerto':>9}{'1º palp.':>10}{'perg. méd.':>12}{'perg. máx':>11}"
        f"{'fallback':>10}{'travou':>8}{'repetiu':>9}{'>30':>6}{'sem resp.':>11}{'exceção':>9}{'status':>9}"
    )
    print(header)
    print("-" * len(header))
    for row in rows:
        status = "OK" if row["gamesWithViolation"] == 0 else "FALHA"
        print(
            f"{row['scenario']:<14}{row['games']:>9}{row['eventualAccuracy'] * 100:>8.1f}%"
            f"{row['firstGuessAccuracy'] * 100:>9.1f}%{row['meanQuestions']:>12.2f}{row['maxQuestions']:>11}"
            f"{row['fallback']:>10}{row['hung']:>8}{row['repeated']:>9}{row['over30']:>6}"
            f"{row['noAnswer']:>11}{row['errors']:>9}{status:>9}"
        )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--sample", type=int, default=DEFAULT_SAMPLE, help="personagens sorteados (padrão 300)")
    parser.add_argument("--seed", type=int, default=DEFAULT_SEED, help="semente da amostra e das partidas")
    parser.add_argument("--processes", type=int, default=None)
    parser.add_argument("--json", type=Path, default=None, help="grava tabela e exemplos de violação")
    args = parser.parse_args()
    if args.sample < 1:
        parser.error("--sample precisa ser maior que zero")

    results = run(args.sample, args.seed, args.processes)
    rows = summarize(results)

    print(
        f"Estresse do motor: {args.sample} personagens x {len(eg.STRESS_SCENARIOS)} cenários = {len(results)} partidas "
        f"(semente {args.seed}; piso de verossimilhança {eg.DEFAULT_LIKELIHOOD_FLOOR}, "
        f"confiança {eg.DEFAULT_EARLY_GUESS_CONFIDENCE}, margem {eg.DEFAULT_MARGIN_THRESHOLD}, orçamento adaptativo)"
    )
    print_table(rows)

    failing = [r for r in results if violations(r)]
    examples = [
        {"scenario": r["scenario"], "target": r["target"], "category": r["category"], "violations": violations(r)}
        for r in failing[:EXAMPLES_PER_VIOLATION]
    ]
    if args.json:
        args.json.write_text(
            json.dumps({"sample": args.sample, "seed": args.seed, "rows": rows, "examples": examples},
                       ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )

    if failing:
        print(f"\nFALHA: {len(failing)} partida(s) violaram critérios. Exemplos:")
        for example in examples:
            print(f"  {example['scenario']} | {example['target']} ({example['category']}): {', '.join(example['violations'])}")
        return 1
    print(f"\nOK: {len(results)} partidas sem violação de critérios.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
