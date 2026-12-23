#!/usr/bin/env python3
"""Converte data/*.json (4 sub-jogos) para o esquema unico em build/*.json.

Uso:  python3 -I docs/roadmap-2.2.0/tools/roadmap_convert.py
Sem argumentos. So biblioteca padrao. Regras em ../ESQUEMA_UNICO.md.

Se houver qualquer erro de dado, imprime todos e sai com codigo 1 sem
gravar nada em build/. Avisos (conteudo fora da regra de jogo) nao impedem a
geracao.
"""

import hashlib
import json
import math
import os
import re
import sys
import unicodedata
from collections import Counter, defaultdict
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[1]
DATA = RAIZ / "data"
BUILD = RAIZ / "build"
VERSAO = 1
MAX_ERROS_IMPRESSOS = 60

# Regras de jogo (SPECS.md)
OPCOES = 4                              # Bandeiras e Logos: 1 certa + 3 distratores
DICAS_BANDEIRA = 3                      # pistas do catalogo de bandeiras
PISTAS_LOGO = 4                         # pistas de texto por marca
LINHAS_FILME = ((3, 4), (4, 5), (5, 6))  # emojis por linha: nivel 1, 2 e 3
FORCA_MIN, FORCA_MAX = 4, 12            # letras por palavra
FORCA_CATEGORIAS_MIN = 5                # a partida solo usa 5 categorias distintas
# Palavra do dia da Forca (ESQUEMA_UNICO.md, secao 2.2)
DIA_INICIO = date(2026, 1, 1)
MULT_DIA = 311
FUSO_BRASILIA = timezone(timedelta(hours=-3))

SLUG = re.compile(r"[a-z0-9]+(?:-[a-z0-9]+)*")
HEX = re.compile(r"#[0-9A-Fa-f]{6}")
FORCA_TEXTO = re.compile(r"[A-Z]+")
TIPO_NOME = {str: "texto", int: "numero inteiro", list: "lista", dict: "objeto"}


def sem_acento(texto):
    return "".join(c for c in unicodedata.normalize("NFD", texto)
                   if unicodedata.category(c) != "Mn")


def chave(texto):
    """Forma de comparacao: sem acento, minuscula, espacos simples."""
    return " ".join(sem_acento(texto).lower().split())


def slug(texto):
    return re.sub(r"[^a-z0-9]+", "-", chave(texto)).strip("-")


def contem_palavra(termo, texto):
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


class Relatorio:
    def __init__(self):
        self.erros = []
        self.avisos = []

    def erro(self, msg):
        self.erros.append(msg)

    def aviso(self, msg):
        self.avisos.append(msg)


# ---------- leitura tolerante: cada helper registra erro e devolve None ----------

def ler_json(arquivo, rel):
    caminho = DATA / arquivo
    if not caminho.is_file():
        rel.erro(f"data/{arquivo}: arquivo nao encontrado")
        return None, None
    bruto = caminho.read_bytes()
    try:
        raw = json.loads(bruto.decode("utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError) as e:
        rel.erro(f"data/{arquivo}: JSON invalido: {e}")
        return None, None
    return raw, hashlib.sha256(bruto).hexdigest()[:12]


def lista_raiz(raw, arquivo, rel):
    if not isinstance(raw, list):
        rel.erro(f"data/{arquivo}: a raiz deve ser uma lista de objetos")
        return []
    itens = []
    for i, x in enumerate(raw):
        if isinstance(x, dict):
            itens.append(x)
        else:
            rel.erro(f"data/{arquivo}[{i}]: o item deve ser um objeto")
    return itens


def campo(obj, nome, tipo, ref, rel):
    if nome not in obj:
        rel.erro(f"{ref}: campo '{nome}' ausente")
        return None
    valor = obj[nome]
    eh_bool_como_int = tipo is int and isinstance(valor, bool)
    if eh_bool_como_int or not isinstance(valor, tipo):
        rel.erro(f"{ref}: campo '{nome}' deve ser {TIPO_NOME[tipo]}, veio {type(valor).__name__}")
        return None
    return valor


def texto(obj, nome, ref, rel):
    valor = campo(obj, nome, str, ref, rel)
    if valor is not None and not valor.strip():
        rel.erro(f"{ref}: campo '{nome}' esta vazio")
        return None
    return valor


def texto_opcional(obj, nome, ref, rel):
    """Campo que pode faltar (vira None). Se existir, precisa ser texto nao vazio."""
    if nome not in obj:
        return None
    return texto(obj, nome, ref, rel)


def textos(obj, nome, ref, rel, minimo=0):
    valor = campo(obj, nome, list, ref, rel)
    if valor is None:
        return None
    if len(valor) < minimo or any(not isinstance(s, str) or not s.strip() for s in valor):
        rel.erro(f"{ref}: campo '{nome}' precisa de {minimo} ou mais textos nao vazios")
        return None
    return valor


def exatos(obj, nome, n, ref, rel):
    valor = textos(obj, nome, ref, rel)
    if valor is not None and len(valor) != n:
        rel.erro(f"{ref}: campo '{nome}' precisa de exatamente {n} textos, veio {len(valor)}")
        return None
    return valor


def nivel_de(obj, ref, rel):
    valor = campo(obj, "dificuldade", int, ref, rel)
    if valor is not None and valor not in (1, 2, 3):
        rel.erro(f"{ref}: dificuldade {valor} fora de 1 a 3")
        return None
    return valor


def montar(id_, nome, aliases, categoria_origem, nivel, pistas, alternativas, extras):
    return {
        "id": id_,
        "nome": nome,
        "aliases": aliases,
        "categoria": slug(categoria_origem),
        "nivel": nivel,
        "pistas": pistas,
        "alternativas": alternativas,
        "extras": extras,
    }


# ---------- conversores: origem -> esquema unico (ver ESQUEMA_UNICO.md, secao 2) ----------

def converter_bandeiras(raw, rel):
    saida = []
    for i, x in enumerate(lista_raiz(raw, "bandeiras.json", rel)):
        ref = f"bandeiras[{i}]"
        antes = len(rel.erros)
        iso = texto(x, "iso", ref, rel)
        if iso is not None and not re.fullmatch(r"[A-Z]{2}", iso):
            rel.erro(f"{ref}: iso '{iso}' deve ter 2 letras maiusculas")
        ref = f"bandeiras[{i}] ({iso})" if iso else ref
        nome = texto(x, "nomePt", ref, rel)
        aliases = textos(x, "aliases", ref, rel)
        continente = texto(x, "continente", ref, rel)
        nivel = nivel_de(x, ref, rel)
        dicas = exatos(x, "dicas", DICAS_BANDEIRA, ref, rel)
        similares = textos(x, "similares", ref, rel, minimo=1)
        capital = texto(x, "capital", ref, rel)
        cores = textos(x, "coresDaBandeira", ref, rel, minimo=1)
        dica = texto_opcional(x, "dica", ref, rel)  # ressalva da capital, fora das pistas
        if len(rel.erros) > antes:
            continue
        saida.append(montar(
            slug(iso), nome, aliases, continente, nivel, dicas,
            [slug(s) for s in similares],
            {"iso": iso, "categoria_original": continente, "capital": capital,
             "coresDaBandeira": cores, "dica": dica},
        ))
    return saida


def converter_forca(raw, rel):
    saida = []
    for i, x in enumerate(lista_raiz(raw, "forca.json", rel)):
        ref = f"forca[{i}]"
        antes = len(rel.erros)
        palavra = texto(x, "palavra", ref, rel)
        ref = f"forca[{i}] ({palavra})" if palavra else ref
        normalizada = texto(x, "normalizada", ref, rel)
        categoria = texto(x, "categoria", ref, rel)
        nivel = nivel_de(x, ref, rel)
        dica = texto(x, "dica", ref, rel)
        if palavra and normalizada:
            esperada = sem_acento(palavra).upper()
            if normalizada != esperada:
                rel.erro(f"{ref}: normalizada '{normalizada}' deveria ser '{esperada}'")
            if not FORCA_TEXTO.fullmatch(normalizada):
                rel.erro(f"{ref}: so pode ter letras A a Z (sem espaco, hifen ou simbolo)")
            letras = len(normalizada)
            if not FORCA_MIN <= letras <= FORCA_MAX:
                rel.erro(f"{ref}: tem {letras} letras (regra: {FORCA_MIN} a {FORCA_MAX})")
        if dica and normalizada and dica_expoe_palavra(dica, normalizada):
            rel.erro(f"{ref}: a dica contem a palavra ou um trecho de 5 letras dela")
        if len(rel.erros) > antes:
            continue
        saida.append(montar(
            slug(normalizada), palavra, [], categoria, nivel, [dica], [],
            {"normalizada": normalizada, "categoria_original": categoria},
        ))
    # Ordem por id: a palavra do dia e o indice nesta ordem (ESQUEMA_UNICO.md, 2.2)
    return sorted(saida, key=lambda it: it["id"])


def converter_filmes(raw, rel):
    saida = []
    ano_max = date.today().year
    for i, x in enumerate(lista_raiz(raw, "filmes.json", rel)):
        ref = f"filmes[{i}]"
        antes = len(rel.erros)
        titulo = texto(x, "titulo", ref, rel)
        ref = f"filmes[{i}] ({titulo})" if titulo else ref
        aliases = textos(x, "aliases", ref, rel)
        ano = campo(x, "ano", int, ref, rel)
        if ano is not None and not 1900 <= ano <= ano_max:
            rel.erro(f"{ref}: ano {ano} fora de 1900 a {ano_max}")
        genero = texto(x, "genero", ref, rel)
        nivel = nivel_de(x, ref, rel)
        emojis = campo(x, "emojis", dict, ref, rel)
        linhas = None
        if emojis is not None:
            linhas = [texto(emojis, n, ref + " emojis", rel) for n in ("nivel1", "nivel2", "nivel3")]
        dica = texto(x, "dica", ref, rel)
        alternativas = textos(x, "alternativas", ref, rel, minimo=1)
        if len(rel.erros) > antes:
            continue
        for n, (linha, (lo, hi)) in enumerate(zip(linhas, LINHAS_FILME), start=1):
            k = len(linha.split())
            if not lo <= k <= hi:
                rel.erro(f"{ref}: linha de emoji {n} tem {k} emojis (regra: {lo} a {hi})")
        if len(rel.erros) > antes:
            continue
        saida.append(montar(
            slug(titulo), titulo, aliases, genero, nivel, linhas,
            [slug(a) for a in alternativas],
            {"ano": ano, "dica": dica, "categoria_original": genero},
        ))
    return saida


def converter_logos(raw, rel):
    saida = []
    marcas = raw.get("marcas") if isinstance(raw, dict) else None
    if not isinstance(marcas, list):
        rel.erro("data/logos.json: esperado objeto com a lista 'marcas'")
        return saida
    for i, x in enumerate(marcas):
        if not isinstance(x, dict):
            rel.erro(f"data/logos.json marcas[{i}]: o item deve ser um objeto")
            continue
        ref = f"logos[{i}]"
        antes = len(rel.erros)
        nome = texto(x, "nome", ref, rel)
        ref = f"logos[{i}] ({nome})" if nome else ref
        aliases = textos(x, "aliases", ref, rel)
        categoria = texto(x, "categoria", ref, rel)
        nivel = nivel_de(x, ref, rel)
        pistas = exatos(x, "dicas", PISTAS_LOGO, ref, rel)
        if len(rel.erros) > antes:
            continue
        saida.append(montar(
            slug(nome), nome, aliases, categoria, nivel, pistas, [],
            {"categoria_original": categoria},
        ))
    return saida


JOGOS = [
    ("bandeiras", "bandeiras.json", converter_bandeiras),
    ("forca", "forca.json", converter_forca),
    ("filmes", "filmes.json", converter_filmes),
    ("logos", "logos.json", converter_logos),
]


def textos_de_pista(jogo, it):
    """Textos em que o nome ou alias NAO pode aparecer (anti-spoiler)."""
    if jogo == "filmes":
        return [it["extras"]["dica"]]  # emojis nao sao checados; a dica em texto sim
    if jogo == "bandeiras" and it["extras"]["dica"]:
        return it["pistas"] + [it["extras"]["dica"]]
    return it["pistas"]


def validar_colecao(jogo, itens, rel):
    ids = Counter(it["id"] for it in itens)
    for id_, qtd in ids.items():
        if qtd > 1:
            rel.erro(f"{jogo}: id '{id_}' duplicado ({qtd} itens)")
    donos = {}
    for it in itens:
        ref = f"{jogo}:{it['id']}"
        if not SLUG.fullmatch(it["id"]):
            rel.erro(f"{ref}: id invalido")
        if not SLUG.fullmatch(it["categoria"]):
            rel.erro(f"{ref}: categoria '{it['categoria']}' nao vira slug")
        if it["nivel"] not in (1, 2, 3):
            rel.erro(f"{ref}: nivel {it['nivel']} fora de 1 a 3")
        for nome in [it["nome"]] + it["aliases"]:
            k = chave(nome)
            if not k:
                rel.erro(f"{ref}: nome ou alias vazio apos normalizacao")
            elif k in donos and donos[k] != it["id"]:
                rel.erro(f"{ref}: nome ou alias '{nome}' colide com o item '{donos[k]}'")
            else:
                donos.setdefault(k, it["id"])
        for nome in [it["nome"]] + it["aliases"]:
            for trecho in textos_de_pista(jogo, it):
                if contem_palavra(nome, trecho):
                    rel.erro(f"{ref}: '{nome}' aparece numa pista (spoiler)")
                    break
        alt = it["alternativas"]
        if len(set(alt)) != len(alt):
            rel.erro(f"{ref}: alternativas repetidas")
        for a in alt:
            if a == it["id"]:
                rel.erro(f"{ref}: alternativa aponta para o proprio item")
            elif a not in ids:
                rel.erro(f"{ref}: alternativa '{a}' nao existe em {jogo}")


def validar_regras(jogo, itens, rel):
    """Contagens que o jogo precisa para sortear (SPECS.md, secao 0 e secao 4)."""
    if jogo == "bandeiras":
        por_nivel = Counter(it["nivel"] for it in itens)
        for n in (1, 2, 3):
            if por_nivel[n] < OPCOES:
                rel.erro(f"bandeiras: nivel {n} tem {por_nivel[n]} itens; {OPCOES} opcoes exigem {OPCOES}")
    elif jogo == "logos":
        por_cat = Counter(it["categoria"] for it in itens)
        for cat, qtd in por_cat.items():
            if qtd < OPCOES:
                rel.erro(f"logos: categoria '{cat}' tem {qtd} marcas; {OPCOES} opcoes exigem {OPCOES}")
    elif jogo == "forca":
        niveis = defaultdict(set)
        for it in itens:
            niveis[it["categoria"]].add(it["nivel"])
        if len(niveis) < FORCA_CATEGORIAS_MIN:
            rel.erro(f"forca: {len(niveis)} categorias; a partida solo exige {FORCA_CATEGORIAS_MIN}")
        for cat, presentes in sorted(niveis.items()):
            for n in (1, 2, 3):
                if n not in presentes:
                    rel.erro(f"forca: categoria '{cat}' sem palavra de nivel {n}")


def palavra_do_dia(itens, hoje):
    """Indice e item da palavra do dia (ESQUEMA_UNICO.md, secao 2.2)."""
    n = len(itens)
    k = (hoje - DIA_INICIO).days
    i = (k * MULT_DIA) % n
    return i, itens[i]


def gravar(caminho, obj):
    BUILD.mkdir(parents=True, exist_ok=True)
    tmp = caminho.with_name(caminho.name + ".tmp")
    tmp.write_text(json.dumps(obj, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    os.replace(tmp, caminho)


def main():
    rel = Relatorio()
    lidos = []
    for jogo, arquivo, conv in JOGOS:
        raw, sha = ler_json(arquivo, rel)
        if raw is None:
            continue
        itens = conv(raw, rel)
        validar_colecao(jogo, itens, rel)
        validar_regras(jogo, itens, rel)
        fonte = raw.get("fonte_dados") if isinstance(raw, dict) else None
        lidos.append((jogo, arquivo, sha, itens, fonte))

    if rel.erros:
        print(f"roadmap_convert: {len(rel.erros)} erro(s). Nada foi gravado em build/.", file=sys.stderr)
        for e in rel.erros[:MAX_ERROS_IMPRESSOS]:
            print(f"  ERRO {e}", file=sys.stderr)
        if len(rel.erros) > MAX_ERROS_IMPRESSOS:
            print(f"  ... e mais {len(rel.erros) - MAX_ERROS_IMPRESSOS}", file=sys.stderr)
        return 1

    print("roadmap_convert: OK")
    for jogo, arquivo, sha, itens, fonte in lidos:
        env = {"version": VERSAO, "origem": f"data/{arquivo}"}
        if fonte:
            env["fonte"] = fonte
        env["items"] = itens
        gravar(BUILD / arquivo, env)
        niveis = Counter(it["nivel"] for it in itens)
        resumo = " ".join(f"{n}={niveis.get(n, 0)}" for n in (1, 2, 3))
        print(f"  {jogo:<10} {len(itens):>4} itens  niveis {resumo}  "
              f"origem sha256:{sha}  -> build/{arquivo}")
        if jogo == "forca":
            hoje = datetime.now(FUSO_BRASILIA).date()
            i, item = palavra_do_dia(itens, hoje)
            print(f"  palavra do dia em {hoje:%d/%m/%Y} (Brasilia): indice {i} de {len(itens)}, "
                  f"{item['nome']}")
            if math.gcd(MULT_DIA, len(itens)) != 1:
                rel.aviso(f"forca: mdc({MULT_DIA}, {len(itens)}) != 1; o ciclo da palavra do dia fica menor")
    if rel.avisos:
        print(f"Avisos ({len(rel.avisos)}), nao bloqueiam:")
        for a in rel.avisos:
            print(f"  - {a}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
