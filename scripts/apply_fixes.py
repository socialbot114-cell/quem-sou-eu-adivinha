#!/usr/bin/env python3
"""Apply the reviewed catalog fixes in scripts/patches/*.json, idempotently.

Only entries with status "aplicar" and concordam=true are touched. An entry whose
current value already equals valor_novo is skipped; one whose current value equals
neither valor_antigo nor valor_novo is a conflict and aborts the run before any write.
After writing, scripts/validate_content.py runs; if it fails, the original bytes are restored.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_PATCH = ROOT / "scripts/patches/2.4.0-fixes.json"
VALIDATOR = ROOT / "scripts/validate_content.py"


def dump(data: dict) -> str:
    return json.dumps(data, indent=2, ensure_ascii=False) + "\n"


def get_path(obj: dict, dotted: str):
    head, *rest = dotted.split(".")
    if not rest:
        return obj, head
    parent = obj[head]
    return parent, rest[0]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--patch", type=Path, default=DEFAULT_PATCH)
    parser.add_argument("--dry-run", action="store_true", help="report what would change without writing")
    args = parser.parse_args()

    patch = json.loads(args.patch.read_text(encoding="utf-8"))
    fixes = patch.get("fixes", [])
    by_file: dict[Path, list[dict]] = {}
    skipped_status = 0
    for fix in fixes:
        if fix.get("status") != "aplicar" or fix.get("concordam") is not True:
            skipped_status += 1
            continue
        by_file.setdefault(ROOT / fix["arquivo"], []).append(fix)

    applied = already = conflicts = 0
    originals: dict[Path, bytes] = {}
    for path, entries in by_file.items():
        original = path.read_bytes()
        data = json.loads(original.decode("utf-8"))
        if dump(data).encode("utf-8") != original:
            print(f"ABORT {path.name}: formatacao nao reproduzivel; nada foi escrito", file=sys.stderr)
            return 2
        people = {p["id"]: p for p in data["people"]}
        changed = False
        for fix in entries:
            person = people.get(fix["id"])
            if person is None:
                print(f"CONFLITO {fix['id']}: id ausente em {path.name}", file=sys.stderr)
                conflicts += 1
                continue
            holder, key = get_path(person, fix["campo"])
            current = holder.get(key)
            if current == fix["valor_novo"]:
                already += 1
                continue
            if current != fix["valor_antigo"]:
                print(f"CONFLITO {fix['id']} {fix['campo']}: atual={current!r}, esperado={fix['valor_antigo']!r}", file=sys.stderr)
                conflicts += 1
                continue
            holder[key] = fix["valor_novo"]
            applied += 1
            changed = True
            print(f"APLICADO {fix['id']} {fix['campo']}: {fix['valor_antigo']} -> {fix['valor_novo']}")
        if conflicts:
            print("ABORT: conflitos encontrados; nada foi escrito", file=sys.stderr)
            return 3
        if changed and not args.dry_run:
            originals[path] = original
            path.write_text(dump(data), encoding="utf-8")

    if not args.dry_run and originals:
        result = subprocess.run([sys.executable, str(VALIDATOR)], cwd=ROOT, capture_output=True, text=True)
        print(result.stdout.strip())
        if result.returncode != 0:
            for path, original in originals.items():
                path.write_bytes(original)
            print("VALIDACAO FALHOU; arquivos restaurados:\n" + result.stderr, file=sys.stderr)
            return 1
    elif args.dry_run:
        print("dry-run: nada escrito")

    print(f"resumo: aplicados={applied} ja_aplicados={already} conflitos={conflicts} "
          f"fora_do_criterio_ou_pendentes={skipped_status} pendentes_recalculo={len(patch.get('recalculo_matriz_pendente', []))}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
