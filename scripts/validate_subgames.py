#!/usr/bin/env python3
"""Valida os JSONs dos sub-jogos em iosApp/Resources/SubGames (esquema unico).

Regras: docs/roadmap-2.2.0/ESQUEMA_UNICO.md (secao 1 e 3) e tools/roadmap_convert.py.
Uso: python3 -I scripts/validate_subgames.py [pasta]
Imprime o resumo e sai com codigo 1 se houver qualquer erro.
"""
import datetime
import json
import pathlib
import re
import sys
import unicodedata
from collections import Counter, defaultdict

PASTA_PADRAO = pathlib.Path(__file__).resolve().parent.parent / "iosApp" / "Resources" / "SubGames"
JOGOS = ("bandeiras", "forca", "filmes", "logos")
SLUG = re.compile(r"[a-z0-9]+(?:-[a-z0-9]+)*")
FORCA_TEXTO = re.compile(r"[A-Z]{4,12}")
LINHAS_FILME = ((3, 4), (4, 5), (5, 6))  # emojis por linha: nivel 1, 2 e 3
OPCOES = 4
MIN_DISTRATORES = 4
MIN_CATEGORIAS_FORCA = 5
ANO_MIN_FILME = 1900
PALAVRA_DICA_MIN = 5  # palavra da resposta com 5+ letras nao pode aparecer na dica
NIVEL_PROP_MIN = 0.15  # aviso (nao erro) se um nivel ficar com menos de 15% ou mais de 50% dos itens
NIVEL_PROP_MAX = 0.50
CAMPOS = {
    "id": str,
    "nome": str,
    "aliases": list,
    "categoria": str,
    "nivel": int,
    "pistas": list,
    "alternativas": list,
    "extras": dict,
}


def sem_acento(texto):
    return "".join(c for c in unicodedata.normalize("NFD", texto)
                   if unicodedata.category(c) != "Mn")


def chave(texto):
    """Forma de comparacao: sem acento, minuscula, espacos simples."""
    return " ".join(sem_acento(texto).lower().split())


def contem_palavra(termo, texto):
    """Palavra inteira: 'Brasil' nao casa com 'Brasilia'."""
    padrao = r"(?<![a-z0-9])" + re.escape(chave(termo)) + r"(?![a-z0-9])"
    return re.search(padrao, chave(texto)) is not None


def dica_expoe_palavra(dica, normalizada):
    """Regra da Forca: a dica nao pode ter a palavra nem um trecho de 5 letras dela."""
    d = sem_acento(dica).upper()
    if len(normalizada) <= 5:
        trechos = [normalizada]
    else:
        trechos = [normalizada[i:i + 5] for i in range(len(normalizada) - 4)]
    return any(t in d for t in trechos)


def e_emoji(token):
    """Token sem letras nem digitos: simbolos acima de U+2000 (emoji, ZWJ, variacao)."""
    return all(ord(c) >= 0x2000 or c in "‍️" for c in token)


class Relatorio:
    def __init__(self):
        self.erros = []
        self.avisos = []

    def erro(self, msg):
        self.erros.append(msg)

    def aviso(self, msg):
        self.avisos.append(msg)


def carregar(pasta, jogo, rel):
    caminho = pasta / f"{jogo}.json"
    try:
        raw = json.loads(caminho.read_text(encoding="utf-8"))
    except FileNotFoundError:
        rel.erro(f"{jogo}: arquivo ausente ({caminho})")
        return None
    except (OSError, ValueError) as exc:
        rel.erro(f"{jogo}: JSON invalido: {exc}")
        return None
    if not isinstance(raw, dict) or raw.get("version") != 1:
        rel.erro(f"{jogo}: envelope sem version 1")
        return None
    itens = raw.get("items")
    if type(itens) is not list or not itens:
        rel.erro(f"{jogo}: 'items' ausente ou vazio")
        return None
    return itens


def checar_campos(jogo, itens, rel):
    """Campos obrigatorios e tipos. Devolve so os itens bem formados."""
    validos = []
    for i, it in enumerate(itens):
        if not isinstance(it, dict):
            rel.erro(f"{jogo}[{i}]: item nao e objeto")
            continue
        ref = f"{jogo}:{it.get('id', i)}"
        faltando = [c for c, t in CAMPOS.items() if type(it.get(c)) is not t]
        if faltando:
            rel.erro(f"{ref}: campo ausente ou de tipo errado: {', '.join(faltando)}")
            continue
        validos.append(it)
    return validos


def checar_comum(jogo, itens, rel):
    ids = Counter(it["id"] for it in itens)
    for id_, qtd in ids.items():
        if qtd > 1:
            rel.erro(f"{jogo}: id '{id_}' duplicado ({qtd} itens)")
    donos = {}
    for it in itens:
        ref = f"{jogo}:{it['id']}"
        ex = it["extras"]
        if not SLUG.fullmatch(it["id"]):
            rel.erro(f"{ref}: id nao e slug")
        if not SLUG.fullmatch(it["categoria"]):
            rel.erro(f"{ref}: categoria '{it['categoria']}' nao e slug")
        if it["nivel"] not in (1, 2, 3):
            rel.erro(f"{ref}: nivel {it['nivel']} fora de 1 a 3")
        if type(ex.get("categoria_original")) is not str:
            rel.erro(f"{ref}: extras.categoria_original ausente")
        if not it["nome"].strip():
            rel.erro(f"{ref}: nome vazio")
        if not it["pistas"] or any(type(p) is not str or not p.strip() for p in it["pistas"]):
            rel.erro(f"{ref}: pistas vazias ou nao textuais")

        nomes = [it["nome"]] + it["aliases"]
        for a in it["aliases"]:
            if type(a) is not str or not chave(a):
                rel.erro(f"{ref}: alias vazio ou nao textual")
            elif a != " ".join(a.split()):
                # Alias e texto de exibicao; a comparacao (sem acento, sem caixa) e feita por chave().
                rel.erro(f"{ref}: alias '{a}' com espaco sobrando")
        if len(set(it["aliases"])) != len(it["aliases"]):
            rel.erro(f"{ref}: aliases repetidos")
        for nome in nomes:
            if type(nome) is not str:
                continue
            k = chave(nome)
            if not k:
                continue
            if k in donos and donos[k] != it["id"]:
                # Nome ou alias igual ao de outro item: a resposta ficaria ambigua.
                if nome == it["nome"]:
                    rel.erro(f"{ref}: '{nome}' colide com o item '{donos[k]}'")
                else:
                    rel.erro(f"{ref}: alias '{nome}' duplica o item '{donos[k]}' (alias duplicado entre itens)")
            else:
                donos.setdefault(k, it["id"])

        textos = list(it["pistas"])
        if jogo == "filmes":
            dica = ex.get("dica")
            textos = [dica] if type(dica) is str else []
        elif jogo == "bandeiras" and type(ex.get("dica")) is str:
            textos.append(ex["dica"])
        for nome in nomes:
            if type(nome) is not str or not chave(nome):
                continue
            if any(contem_palavra(nome, t) for t in textos):
                rel.erro(f"{ref}: '{nome}' aparece numa pista (spoiler)")

        alt = it["alternativas"]
        if any(type(a) is not str for a in alt):
            rel.erro(f"{ref}: alternativas nao textuais")
        elif len(set(alt)) != len(alt):
            rel.erro(f"{ref}: alternativas repetidas")
        for a in alt:
            if a == it["id"]:
                rel.erro(f"{ref}: alternativa aponta para o proprio item")
            elif a not in ids:
                rel.erro(f"{ref}: alternativa '{a}' nao existe em {jogo}")


def checar_bandeiras(itens, rel):
    ids = {it["id"] for it in itens}
    por_continente = defaultdict(set)
    for it in itens:
        por_continente[it["categoria"]].add(it["id"])
    for it in itens:
        ref = f"bandeiras:{it['id']}"
        ex = it["extras"]
        if len(it["pistas"]) != 3:
            rel.erro(f"{ref}: {len(it['pistas'])} dicas; esperado 3")
        if type(ex.get("capital")) is not str or not ex["capital"].strip():
            rel.erro(f"{ref}: capital ausente")
        if type(ex.get("coresDaBandeira")) is not list or not ex["coresDaBandeira"]:
            rel.erro(f"{ref}: coresDaBandeira ausente")
        dica = ex.get("dica")
        if dica is not None and (type(dica) is not str or not dica.strip()):
            rel.erro(f"{ref}: extras.dica existe mas esta vazia")
        similares = {a for a in it["alternativas"] if a in ids}
        candidatos = (similares | por_continente[it["categoria"]]) - {it["id"]}
        if len(candidatos) < MIN_DISTRATORES:
            rel.erro(f"{ref}: {len(candidatos)} distratores possiveis; minimo {MIN_DISTRATORES}")


def checar_forca(itens, rel):
    categorias = defaultdict(set)
    for it in itens:
        ref = f"forca:{it['id']}"
        norm = it["extras"].get("normalizada")
        if type(norm) is not str:
            rel.erro(f"{ref}: extras.normalizada ausente")
            continue
        if norm != sem_acento(it["nome"]).upper():
            rel.erro(f"{ref}: normalizada '{norm}' diferente de '{sem_acento(it['nome']).upper()}'")
        if not FORCA_TEXTO.fullmatch(norm):
            rel.erro(f"{ref}: '{norm}' tem caractere fora de A-Z ou nao tem 4 a 12 letras")
        if it["id"] != norm.lower():
            rel.erro(f"{ref}: id nao corresponde a normalizada")
        if len(it["pistas"]) != 1:
            rel.erro(f"{ref}: {len(it['pistas'])} dicas; esperado 1")
        if any(dica_expoe_palavra(p, norm) for p in it["pistas"]):
            rel.erro(f"{ref}: dica contem a palavra ou trecho de 5 letras dela")
        categorias[it["categoria"]].add(it["nivel"])
    if len(categorias) < MIN_CATEGORIAS_FORCA:
        rel.erro(f"forca: {len(categorias)} categorias; minimo {MIN_CATEGORIAS_FORCA}")
    for cat, presentes in sorted(categorias.items()):
        for n in (1, 2, 3):
            if n not in presentes:
                rel.erro(f"forca: categoria '{cat}' sem palavra de nivel {n}")


def checar_filmes(itens, rel):
    ano_max = datetime.date.today().year
    for it in itens:
        ref = f"filmes:{it['id']}"
        ex = it["extras"]
        ano = ex.get("ano")
        if type(ano) is not int or not ANO_MIN_FILME <= ano <= ano_max:
            rel.erro(f"{ref}: ano {ano} fora de {ANO_MIN_FILME} a {ano_max}")
        if type(ex.get("dica")) is not str or not ex["dica"].strip():
            rel.erro(f"{ref}: dica em texto ausente")
        if len(it["pistas"]) != 3:
            rel.erro(f"{ref}: {len(it['pistas'])} linhas de emoji; esperado 3")
            continue
        for n, (linha, (lo, hi)) in enumerate(zip(it["pistas"], LINHAS_FILME), 1):
            tokens = linha.split()
            if not tokens or not all(e_emoji(t) for t in tokens):
                rel.erro(f"{ref}: linha {n} nao e so emoji")
            elif not lo <= len(tokens) <= hi:
                rel.erro(f"{ref}: linha {n} tem {len(tokens)} emojis; faixa {lo}-{hi}")


def checar_logos(itens, rel):
    por_categoria = Counter(it["categoria"] for it in itens)
    for it in itens:
        if len(it["pistas"]) != 4:
            rel.erro(f"logos:{it['id']}: {len(it['pistas'])} pistas; esperado 4")
    for cat, qtd in sorted(por_categoria.items()):
        if qtd < OPCOES:
            rel.erro(f"logos: categoria '{cat}' tem {qtd} marcas; minimo {OPCOES}")


def checar_niveis(jogo, itens, rel):
    presentes = Counter(it["nivel"] for it in itens)
    for n in (1, 2, 3):
        if not presentes[n]:
            rel.erro(f"{jogo}: nenhum item de nivel {n}")
    return presentes


def checar_equilibrio_niveis(jogo, presentes, total, rel):
    """Aviso: cada nivel deveria ficar entre 15% e 50% dos itens. Nao bloqueia o CI."""
    if not total:
        return
    for n in (1, 2, 3):
        parte = presentes[n] / total
        if not NIVEL_PROP_MIN <= parte <= NIVEL_PROP_MAX:
            rel.aviso(f"{jogo}: nivel {n} tem {presentes[n]} de {total} itens ({parte:.0%}); "
                      f"faixa recomendada {NIVEL_PROP_MIN:.0%} a {NIVEL_PROP_MAX:.0%}")


def checar_dica_palavras(jogo, itens, rel):
    """Dica (bandeiras e filmes) nao pode trazer palavra da resposta com 5+ letras.
    A Forca ja tem a regra mais forte (trecho de 5 letras) em checar_forca."""
    for it in itens:
        dica = it["extras"].get("dica")
        if type(dica) is not str:
            continue
        palavras = {p for p in re.findall(r"[a-z0-9]+", chave(it["nome"])) if len(p) >= PALAVRA_DICA_MIN}
        expostas = sorted(p for p in palavras if contem_palavra(p, dica))
        if expostas:
            rel.erro(f"{jogo}:{it['id']}: dica contem palavra da resposta ({', '.join(expostas)})")


def main(argv):
    pasta = pathlib.Path(argv[1]) if len(argv) > 1 else PASTA_PADRAO
    rel = Relatorio()
    resumo = []
    for jogo in JOGOS:
        bruto = carregar(pasta, jogo, rel)
        if bruto is None:
            continue
        itens = checar_campos(jogo, bruto, rel)
        if not itens:
            continue
        antes = len(rel.erros)
        antes_avisos = len(rel.avisos)
        checar_comum(jogo, itens, rel)
        niveis = checar_niveis(jogo, itens, rel)
        checar_equilibrio_niveis(jogo, niveis, len(itens), rel)
        if jogo in ("bandeiras", "filmes"):
            checar_dica_palavras(jogo, itens, rel)
        if jogo == "bandeiras":
            checar_bandeiras(itens, rel)
        elif jogo == "forca":
            checar_forca(itens, rel)
        elif jogo == "filmes":
            checar_filmes(itens, rel)
        elif jogo == "logos":
            checar_logos(itens, rel)
        erros = len(rel.erros) - antes
        avisos = len(rel.avisos) - antes_avisos
        status = "OK" if erros == 0 else f"{erros} erro(s)"
        if avisos:
            status += f", {avisos} aviso(s)"
        resumo.append(f"{jogo:<10} {len(itens):>4} itens  niveis 1/2/3 = "
                      f"{niveis[1]}/{niveis[2]}/{niveis[3]}  {status}")

    for linha in resumo:
        print(linha)
    for msg in rel.avisos:
        print(f"AVISO {msg}")
    if rel.erros:
        for msg in rel.erros:
            print(f"ERRO {msg}", file=sys.stderr)
        print(f"validate_subgames: {len(rel.erros)} erro(s)", file=sys.stderr)
        return 1
    print(f"validate_subgames: OK ({len(rel.avisos)} aviso(s))")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
