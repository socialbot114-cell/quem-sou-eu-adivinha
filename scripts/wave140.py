#!/usr/bin/env python3
"""Ajuda dos agentes da onda 1.4.0 (sem rede).

  wave140.py vocab "<Categoria>"            etiquetas permitidas, com a pergunta de cada uma
  wave140.py existing ["<Categoria>"]       nomes que já estão no jogo (para não repetir)
  wave140.py listar "<Categoria>"           id | nome | profissão | categoria, para revisar o que já existe
  wave140.py listar DEMAIS                  o mesmo, para todas as categorias exceto Animais, Futebol e Artistas brasileiros
  wave140.py check <slug>                   valida docs/content/waves/v140/<slug>.jsonl
"""
from __future__ import annotations

import collections
import json
import re
import sys
import unicodedata
from pathlib import Path

ROOT = Path(__file__).parents[1]
KB = ROOT / "iosApp/Resources/KnowledgeBase"
WAVE = ROOT / "docs/content/waves/v140"
VOCAB = json.loads((WAVE / "vocab.json").read_text(encoding="utf-8"))
FLAGS = {"football", "artist", "creator", "politician", "historical"}
PERSON_FIELDS = ("name", "title", "category", "gender", "birth", "alive", "country", "profession", "yes")
ANIMAL_FIELDS = ("name", "title", "category", "profession", "emoji", "yes")


def norm(text: str) -> str:
    text = unicodedata.normalize("NFKD", text)
    return re.sub(r"[^a-z0-9]+", " ", "".join(c for c in text if not unicodedata.combining(c)).lower()).strip()


def catalog() -> list[dict]:
    people = []
    for name in ("knowledge.json", "character-expansion.json"):
        people += json.loads((KB / name).read_text(encoding="utf-8"))["people"]
    return people


def load(path: Path) -> tuple[list[dict], list[str]]:
    rows, errors = [], []
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if not line.strip():
            continue
        try:
            rows.append(json.loads(line))
        except json.JSONDecodeError as error:
            errors.append(f"linha {number}: JSON inválido ({error})")
    return rows, errors


def check(slug: str) -> int:
    path = WAVE / f"{slug}.jsonl"
    rows, errors = load(path)
    taken = {norm(p["name"]): "já está no jogo" for p in catalog()}
    for other in WAVE.glob("*.jsonl"):
        if other != path and not other.name.startswith("existentes"):
            for row in load(other)[0]:
                taken.setdefault(norm(str(row.get("name", ""))), f"já está em {other.name}")
    seen, repeated = set(), []
    signatures: dict[tuple, list[str]] = collections.defaultdict(list)
    for index, row in enumerate(rows, 1):
        label = f"linha {index} {row.get('name')!r}"
        category = row.get("category")
        if category not in VOCAB:
            errors.append(f"{label}: categoria inválida {category!r}")
            continue
        fields = ANIMAL_FIELDS if category == "Animais" else PERSON_FIELDS
        missing = [f for f in fields if row.get(f) in (None, "", [])]
        if missing:
            errors.append(f"{label}: faltam {missing}")
            continue
        allowed = set(VOCAB[category]) | FLAGS
        unknown = [tag for tag in row["yes"] + row.get("unsure", []) if tag not in allowed]
        if unknown:
            errors.append(f"{label}: etiquetas fora do vocabulário de {category}: {unknown}")
        if category != "Animais":
            if row["gender"] not in ("M", "F") or not isinstance(row["birth"], int) or row["alive"] not in (0, 1):
                errors.append(f"{label}: gender deve ser M ou F, birth inteiro, alive 0 ou 1")
        key = norm(str(row["name"]))
        if key in taken:
            repeated.append(f"{row['name']} ({taken[key]})")
        elif key in seen:
            repeated.append(f"{row['name']} (repetido neste arquivo)")
        seen.add(key)
        base = () if category == "Animais" else (row["gender"], row["alive"], row["birth"] // 10, row["country"])
        signatures[(category, base, tuple(sorted(row["yes"])))].append(str(row["name"]))
    twins = [names for names in signatures.values() if len(names) > 1]
    print(f"{path.name}: {len(rows)} linhas por categoria {dict(collections.Counter(r.get('category') for r in rows))}")
    if errors:
        print(f"ERROS ({len(errors)}):")
        for error in errors[:40]:
            print(f"  - {error}")
    else:
        print("sem erros de formato")
    if repeated:
        print(f"REPETIDOS ({len(repeated)}), remova estas linhas: {repeated[:60]}")
    else:
        print("sem repetidos")
    if twins:
        print(f"GÊMEOS ({len(twins)} grupos com as mesmas respostas; acrescente uma etiqueta verdadeira que os separe, ou remova o menos famoso): {twins[:20]}")
    else:
        print("sem gêmeos")
    return 1 if errors or repeated else 0


def listar(arg: str) -> None:
    people = catalog()
    if arg == "DEMAIS":
        selected = [p for p in people if not set(p["categories"]) & {"Animais", "Futebol", "Artistas brasileiros"}]
    else:
        selected = [p for p in people if arg in p["categories"]]
    for person in selected:
        print(f"{person['id']} | {person['name']} | {person.get('profession', '')} | {person['categories'][0]}")
    print(f"total: {len(selected)}", file=sys.stderr)


def main() -> int:
    command, args = sys.argv[1], sys.argv[2:]
    if command == "vocab":
        for attribute, text in VOCAB[args[0]].items():
            print(f"{attribute} | {text}")
    elif command == "existing":
        selected = [p for p in catalog() if not args or args[0] in p["categories"]]
        print("; ".join(sorted(p["name"] for p in selected)))
    elif command == "listar":
        listar(args[0])
    elif command == "check":
        return check(args[0])
    else:
        print(__doc__)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
