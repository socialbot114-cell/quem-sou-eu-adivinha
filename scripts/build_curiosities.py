#!/usr/bin/env python3
"""Valida (e, com --write, normaliza) iosApp/Resources/KnowledgeBase/curiosidades.json.

Formato: {"version": 1, "items": {<id>: {"texto": <PT-BR, 1 frase, <= 140 caracteres>,
"fonte": <URL https da Wikipedia ou Wikidata>}}}

Erros (saída 1): JSON inválido ou com chave duplicada, versão diferente de 1, id que não existe
em character-expansion.json nem em knowledge.json, texto vazio ou longo demais, texto repetido
entre personagens, fonte fora da Wikipedia/Wikidata.

Uso:
  python3 -I scripts/build_curiosities.py          # só valida
  python3 -I scripts/build_curiosities.py --write  # valida e regrava no formato canônico
"""

import json
import sys
from pathlib import Path
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parent.parent
KB = ROOT / "iosApp" / "Resources" / "KnowledgeBase"
CURIOSITIES = KB / "curiosidades.json"
PEOPLE_FILES = [KB / "character-expansion.json", KB / "knowledge.json"]
MAX_LEN = 140
ALLOWED_HOSTS = {"pt.wikipedia.org", "en.wikipedia.org", "wikidata.org", "www.wikidata.org"}


def no_duplicate_keys(pairs):
    obj = {}
    for key, value in pairs:
        if key in obj:
            raise ValueError(f"chave duplicada no JSON: {key}")
        obj[key] = value
    return obj


def load_people_ids():
    ids = set()
    for path in PEOPLE_FILES:
        data = json.loads(path.read_text(encoding="utf-8"))
        ids.update(person["id"] for person in data["people"])
    return ids


def validate(data, known_ids):
    errors = []
    if set(data.keys()) != {"version", "items"}:
        errors.append(f"chaves de topo inesperadas: {sorted(data.keys())}")
    if data.get("version") != 1:
        errors.append(f"version deve ser 1, veio {data.get('version')!r}")
    items = data.get("items")
    if not isinstance(items, dict):
        errors.append("items deve ser um objeto")
        return errors

    seen_texts = {}
    for item_id, item in items.items():
        where = f"[{item_id}]"
        if item_id not in known_ids:
            errors.append(f"{where} id não existe em character-expansion.json nem em knowledge.json")
        if not isinstance(item, dict) or set(item.keys()) != {"texto", "fonte"}:
            errors.append(f"{where} precisa ter exatamente as chaves texto e fonte")
            continue

        texto = item["texto"]
        if not isinstance(texto, str) or not texto.strip():
            errors.append(f"{where} texto vazio")
        else:
            if texto != texto.strip():
                errors.append(f"{where} texto com espaço nas pontas")
            if len(texto) > MAX_LEN:
                errors.append(f"{where} texto com {len(texto)} caracteres (máximo {MAX_LEN})")
            if texto in seen_texts:
                errors.append(f"{where} texto repetido de [{seen_texts[texto]}]")
            seen_texts.setdefault(texto, item_id)

        fonte = item["fonte"]
        parsed = urlparse(fonte) if isinstance(fonte, str) else None
        if not parsed or parsed.scheme != "https" or parsed.hostname not in ALLOWED_HOSTS:
            errors.append(f"{where} fonte deve ser https de Wikipedia ou Wikidata: {fonte!r}")
    return errors


def canonical_text(data):
    return json.dumps(data, ensure_ascii=False, indent=2, sort_keys=True) + "\n"


def main(argv):
    write = "--write" in argv
    try:
        data = json.loads(CURIOSITIES.read_text(encoding="utf-8"), object_pairs_hook=no_duplicate_keys)
    except (OSError, ValueError) as error:
        print(f"ERRO: não foi possível ler {CURIOSITIES}: {error}")
        return 1

    errors = validate(data, load_people_ids())
    if errors:
        for line in errors:
            print("ERRO:", line)
        print(f"{len(errors)} erro(s) em {len(data.get('items', {}))} itens. Nada foi gravado.")
        return 1

    if write:
        CURIOSITIES.write_text(canonical_text(data), encoding="utf-8")
        print(f"Gravado no formato canônico: {CURIOSITIES}")
    print(f"OK: {len(data['items'])} curiosidades válidas.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
