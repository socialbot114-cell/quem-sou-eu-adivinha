#!/usr/bin/env python3
"""Gera as notas de versao (item 98 da lista de 100 ideias) a partir de store-kit/RELEASE_<versao>.md e do git log.

Uso: python3 -I scripts/release_notes.py <versao> [--since REF] [--out ARQUIVO]

- Texto para a App Store: o primeiro bloco ```text depois do cabecalho "## (a)" do RELEASE_<versao>.md.
  Limite da App Store: 4000 caracteres; acima disso o script sai com erro.
- Alteracoes: commits sem merge de REF..HEAD. Padrao REF = main. Se o ref nao existir, usa os 20 ultimos commits.
- Sem --out, imprime em stdout. Com --out, grava o arquivo indicado (o script nao grava dentro do repositorio por conta propria).
"""
import argparse
import pathlib
import re
import subprocess
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
LIMITE_APP_STORE = 4000
BLOCO = re.compile(r"^```text\s*\n(.*?)^```\s*$", re.MULTILINE | re.DOTALL)


def texto_app_store(release_md):
    """Primeiro bloco ```text depois de '## (a)'. Erro se nao existir."""
    conteudo = release_md.read_text(encoding="utf-8")
    inicio = re.search(r"^## \(a\)", conteudo, re.MULTILINE)
    if not inicio:
        raise SystemExit(f"{release_md.name}: secao '## (a)' ausente")
    bloco = BLOCO.search(conteudo, inicio.end())
    if not bloco:
        raise SystemExit(f"{release_md.name}: bloco ```text ausente depois de '## (a)'")
    return bloco.group(1).strip("\n")


def commits(ref):
    """Linhas 'hash assunto' de ref..HEAD, sem merges. Devolve (intervalo, linhas, aviso)."""
    intervalo = f"{ref}..HEAD"
    rodar = ["git", "-C", str(RAIZ), "log", "--no-merges", "--pretty=format:%h %s"]
    proc = subprocess.run(rodar + [intervalo], capture_output=True, text=True)
    if proc.returncode != 0:
        proc = subprocess.run(rodar + ["-n", "20", "HEAD"], capture_output=True, text=True)
        if proc.returncode != 0:
            raise SystemExit("git log falhou: " + proc.stderr.strip())
        return "ultimos 20 commits (ref nao encontrado)", proc.stdout.splitlines(), f"ref '{ref}' nao encontrado"
    return intervalo, proc.stdout.splitlines(), None


def montar(versao, texto, intervalo, linhas, aviso):
    partes = [f"# Quem Sou Eu? {versao}", "", "## Novidades (App Store, pt-BR)", "", texto, "",
              f"## Alteracoes ({intervalo})", ""]
    if aviso:
        partes.append(f"Aviso: {aviso}.")
        partes.append("")
    partes.extend(f"- {linha}" for linha in linhas if linha.strip())
    return "\n".join(partes) + "\n"


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("versao", help="ex.: 2.3.0 (usa store-kit/RELEASE_<versao>.md)")
    ap.add_argument("--since", default="main", help="ref inicial do git log (padrao: main)")
    ap.add_argument("--out", help="arquivo de saida (padrao: stdout)")
    args = ap.parse_args(argv[1:])

    release_md = RAIZ / "store-kit" / f"RELEASE_{args.versao}.md"
    if not release_md.exists():
        raise SystemExit(f"arquivo ausente: {release_md.relative_to(RAIZ)}")
    texto = texto_app_store(release_md)
    if len(texto) > LIMITE_APP_STORE:
        print(f"ERRO: texto da App Store com {len(texto)} caracteres; limite {LIMITE_APP_STORE}", file=sys.stderr)
        return 1
    intervalo, linhas, aviso = commits(args.since)
    saida = montar(args.versao, texto, intervalo, linhas, aviso)

    if args.out:
        pathlib.Path(args.out).write_text(saida, encoding="utf-8")
        print(f"release_notes: {len(texto)} caracteres de App Store, {len(linhas)} commits -> {args.out}",
              file=sys.stderr)
    else:
        sys.stdout.write(saida)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
