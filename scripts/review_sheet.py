#!/usr/bin/env python3
"""Gera as planilhas CSV para auditoria humana das 4 bases de sub-jogos (item 85 da lista de 100 ideias).

Entrada: iosApp/Resources/SubGames/{bandeiras,forca,filmes,logos}.json (esquema unico, version 1).
Saida: docs/roadmap-2.3.0/revisao-humana/<jogo>.csv, com as colunas: id, texto, resposta, dica, ok?

- texto: as pistas como aparecem para o jogador, separadas por " | " (emoji no filme).
- resposta: nome; em bandeiras traz a capital, em filmes traz o ano, para o revisor conferir de uma vez.
- dica: extras.dica quando existe (filme, e ressalva de algumas bandeiras); vazio nos demais.
- ok?: vazia. O revisor escreve aqui (ex.: "sim", "trocar", "apagar").

Regenerar nao apaga o trabalho feito: se a linha (texto, resposta e dica) continua igual ao CSV anterior,
o valor de ok? e mantido; se mudou, ok? volta vazio e o script conta essas linhas.

Uso: python3 -I scripts/review_sheet.py [pasta_de_saida]
Rode scripts/validate_subgames.py antes: esta planilha nao valida o conteudo.
"""
import csv
import json
import pathlib
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
PASTA_JOGOS = RAIZ / "iosApp" / "Resources" / "SubGames"
PASTA_SAIDA = RAIZ / "docs" / "roadmap-2.3.0" / "revisao-humana"
JOGOS = ("bandeiras", "forca", "filmes", "logos")
COLUNAS = ["id", "texto", "resposta", "dica", "ok?"]


def carregar_itens(jogo):
    raw = json.loads((PASTA_JOGOS / f"{jogo}.json").read_text(encoding="utf-8"))
    if not isinstance(raw, dict) or raw.get("version") != 1 or not isinstance(raw.get("items"), list):
        raise SystemExit(f"{jogo}.json: envelope invalido; rode scripts/validate_subgames.py")
    return raw["items"]


def linha_de(jogo, it):
    ex = it.get("extras", {})
    resposta = it["nome"]
    if jogo == "bandeiras" and isinstance(ex.get("capital"), str):
        resposta = f"{it['nome']} (capital: {ex['capital']})"
    if jogo == "filmes" and isinstance(ex.get("ano"), int):
        resposta = f"{it['nome']} ({ex['ano']})"
    dica = ex.get("dica") if isinstance(ex.get("dica"), str) else ""
    return {
        "id": it["id"],
        "texto": " | ".join(p for p in it.get("pistas", []) if isinstance(p, str)),
        "resposta": resposta,
        "dica": dica,
    }


def ler_ok_anterior(caminho):
    """Mapa id -> (texto, resposta, dica, ok?) do CSV que ja existe. Vazio se nao houver."""
    if not caminho.exists():
        return {}
    with caminho.open(encoding="utf-8-sig", newline="") as fh:
        return {
            linha["id"]: (linha["texto"], linha["resposta"], linha["dica"], linha.get("ok?", ""))
            for linha in csv.DictReader(fh)
        }


def gerar(jogo, pasta_saida):
    caminho = pasta_saida / f"{jogo}.csv"
    anterior = ler_ok_anterior(caminho)
    linhas, mantidos, mudados = [], 0, 0
    for it in carregar_itens(jogo):
        nova = linha_de(jogo, it)
        ok = ""
        if nova["id"] in anterior:
            t, r, d, marca = anterior[nova["id"]]
            if (t, r, d) == (nova["texto"], nova["resposta"], nova["dica"]):
                ok = marca
                if marca:
                    mantidos += 1
            else:
                mudados += 1
        nova["ok?"] = ok
        linhas.append(nova)

    with caminho.open("w", encoding="utf-8-sig", newline="") as fh:
        escritor = csv.DictWriter(fh, fieldnames=COLUNAS)
        escritor.writeheader()
        escritor.writerows(linhas)
    aviso = f", {mudados} linha(s) mudaram e ficaram sem ok?" if mudados else ""
    print(f"{jogo:<10} {len(linhas):>4} linhas -> {caminho.relative_to(RAIZ)}  ok? mantidos: {mantidos}{aviso}")
    return len(linhas)


def main(argv):
    pasta_saida = pathlib.Path(argv[1]) if len(argv) > 1 else PASTA_SAIDA
    pasta_saida.mkdir(parents=True, exist_ok=True)
    total = sum(gerar(jogo, pasta_saida) for jogo in JOGOS)
    print(f"review_sheet: {total} linhas em {len(JOGOS)} planilhas")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
