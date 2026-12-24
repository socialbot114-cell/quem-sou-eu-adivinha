#!/usr/bin/env python3
"""Mede o tamanho do app (pasta .app ou arquivo .ipa) e compara com scripts/size_budget.json.

Uso: python3 -I scripts/check_app_size.py <caminho.app|.ipa> [scripts/size_budget.json]

- Imprime o tamanho em bytes e em MB (1 MB = 1024 x 1024 bytes).
- Se GITHUB_STEP_SUMMARY existir, grava uma tabela no summary do job.
- baseline_bytes null: ainda sem base. So imprime e grava; nao falha.
- baseline_bytes preenchido: falha (exit 1) se o app crescer mais que max_crescimento_mb em relacao a base.
"""
import json
import os
import pathlib
import sys

MB = 1024 * 1024
PADRAO = pathlib.Path(__file__).resolve().parent / "size_budget.json"


def tamanho(caminho):
    """Bytes de um arquivo, ou soma de todos os arquivos de uma pasta (sem seguir links)."""
    if caminho.is_file():
        return caminho.stat().st_size
    if not caminho.is_dir():
        raise SystemExit(f"tamanho: caminho nao existe: {caminho}")
    total = 0
    for raiz, _pastas, arquivos in os.walk(caminho):
        for nome in arquivos:
            arq = pathlib.Path(raiz) / nome
            if not arq.is_symlink():
                total += arq.stat().st_size
    return total


def gravar_summary(linhas):
    destino = os.environ.get("GITHUB_STEP_SUMMARY")
    if destino:
        with open(destino, "a", encoding="utf-8") as fh:
            fh.write("\n".join(linhas) + "\n")


def main(argv):
    if len(argv) < 2:
        print("uso: check_app_size.py <caminho.app|.ipa> [budget.json]", file=sys.stderr)
        return 2
    alvo = pathlib.Path(argv[1])
    orcamento_path = pathlib.Path(argv[2]) if len(argv) > 2 else PADRAO
    orcamento = json.loads(orcamento_path.read_text(encoding="utf-8"))
    base = orcamento.get("baseline_bytes")
    limite_mb = float(orcamento.get("max_crescimento_mb", 5))

    atual = tamanho(alvo)
    print(f"Tamanho de {alvo.name}: {atual:,} bytes ({atual / MB:.2f} MB)")
    linhas = ["### Tamanho do app", "", f"- Artefato: `{alvo.name}`", f"- Medido: {atual / MB:.2f} MB ({atual:,} bytes)"]

    if base is None:
        msg = "Sem base em scripts/size_budget.json (baseline_bytes null): so medido, sem limite."
        print(msg)
        linhas.append(f"- {msg}")
        gravar_summary(linhas)
        return 0

    crescimento = atual - int(base)
    dentro = crescimento <= limite_mb * MB
    veredito = "dentro do limite" if dentro else "ACIMA do limite"
    msg = (f"Base {int(base) / MB:.2f} MB; crescimento {crescimento / MB:+.2f} MB; "
           f"limite +{limite_mb:g} MB: {veredito}.")
    print(msg)
    linhas.append(f"- {msg}")
    gravar_summary(linhas)
    if not dentro:
        print(f"check_app_size: o app cresceu mais que {limite_mb:g} MB em relacao a base", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
