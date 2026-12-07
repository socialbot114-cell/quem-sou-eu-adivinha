#!/usr/bin/env python3
"""Rede da onda 1.4.0: título da Wikipédia (pt) e fatos do Wikidata de cada proposta. Sem efeito no app.

  wave140_facts.py resolve   título -> item do Wikidata e trecho do artigo (pt; depois busca e en)
  wave140_facts.py facts     sexo, nascimento, morte, nacionalidade, ocupações, prêmios, posição, clubes, classe, peso, status
  wave140_facts.py status    o que já está em cache

Cache em novos personagens/.cache/v140/ (fora do git). A execução é retomável.
"""
from __future__ import annotations

import json
import re
import sys
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).parents[1]
WAVE = ROOT / "docs/content/waves/v140"
CACHE = ROOT / "novos personagens/.cache/v140"
KB = ROOT / "iosApp/Resources/KnowledgeBase"
UA = {"User-Agent": "catalog-research/1.0 (generic client)"}
QLEVER = "https://qlever.dev/api/wikidata"
PREFIXES = (
    "PREFIX wdt: <http://www.wikidata.org/prop/direct/> PREFIX wd: <http://www.wikidata.org/entity/> "
    "PREFIX p: <http://www.wikidata.org/prop/> PREFIX ps: <http://www.wikidata.org/prop/statement/> "
    "PREFIX psn: <http://www.wikidata.org/prop/statement/value/> PREFIX wikibase: <http://wikiba.se/ontology#> "
    "PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#> PREFIX schema: <http://schema.org/> "
)
EXCERPT_LIMIT = 900


def norm(text: str) -> str:
    text = unicodedata.normalize("NFKD", text)
    return re.sub(r"[^a-z0-9]+", " ", "".join(c for c in text if not unicodedata.combining(c)).lower()).strip()


def read(name: str) -> dict:
    path = CACHE / name
    return json.loads(path.read_text(encoding="utf-8")) if path.is_file() else {}


def write(name: str, data: dict) -> None:
    CACHE.mkdir(parents=True, exist_ok=True)
    temporary = CACHE / (name + ".tmp")
    temporary.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
    temporary.replace(CACHE / name)


def form(url: str, params: dict) -> dict:
    data = urllib.parse.urlencode(params).encode()
    for attempt in range(8):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, data=data, headers=UA), timeout=90) as response:
                payload = json.load(response)
            time.sleep(0.3)
            return payload
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError, ConnectionError):
            time.sleep(5 * (attempt + 1))
    raise RuntimeError(f"sem resposta: {url}")


def term(value: dict) -> str:
    return value["value"].rsplit("/", 1)[-1] if value["type"] == "uri" else value["value"]


def sparql(query: str) -> list[dict]:
    body = (PREFIXES + query).encode()
    for attempt in range(8):
        try:
            request = urllib.request.Request(QLEVER, data=body, headers={
                **UA, "Content-type": "application/sparql-query", "Accept": "application/sparql-results+json"})
            with urllib.request.urlopen(request, timeout=150) as response:
                data = json.load(response)
            time.sleep(0.2)
            return [{key: term(value) for key, value in row.items()} for row in data["results"]["bindings"]]
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError, ConnectionError):
            time.sleep(6 * (attempt + 1))
    raise RuntimeError("consulta SPARQL sem resposta")


# Fora de um jogo para todas as idades: condenados por crimes graves ou conhecidos por conteúdo adulto.
BLOCKED = {"Robinho", "Gérard Depardieu", "Trisha Paytas", "Gloria Trevi", "Dr Disrespect", "Shane Dawson", "James Charles"}


def rows() -> list[dict]:
    result = []
    for path in sorted(WAVE.glob("*.jsonl")):
        # A lista de mais lidos (demanda-pt) trouxe criminosos, categorias erradas e profissões no gênero errado:
        # serve de pesquisa, não entra no jogo sem revisão de cada nome.
        if path.name.startswith("existentes") or path.stem == "demanda-pt":
            continue
        for line in path.read_text(encoding="utf-8").splitlines():
            try:
                row = json.loads(line)
            except json.JSONDecodeError:
                continue
            if isinstance(row, dict) and row.get("name") and row.get("title") and row["name"].strip() not in BLOCKED:
                # Sub-categories the agents sometimes used for TV people.
                if row.get("category") in {"Humor", "Jornalismo", "Esportes", "Rádio"}:
                    row["category"] = "TV e novelas"
                row["slug"] = path.stem
                result.append(row)
    return result


def pages(lang: str, titles: list[str]) -> dict[str, dict | None]:
    found: dict[str, dict | None] = {}
    for start in range(0, len(titles), 20):
        chunk = titles[start:start + 20]
        data = form(f"https://{lang}.wikipedia.org/w/api.php", {
            "action": "query", "format": "json", "formatversion": "2", "redirects": "1",
            "prop": "pageprops|extracts|info", "ppprop": "wikibase_item|disambiguation", "inprop": "url",
            "exintro": "1", "explaintext": "1", "exlimit": "20", "titles": "|".join(chunk)})["query"]
        forward = {item["from"]: item["to"] for key in ("normalized", "redirects") for item in data.get(key, [])}
        by_title = {page["title"]: page for page in data.get("pages", [])}
        for title in chunk:
            target = title
            for _ in range(4):
                target = forward.get(target, target)
            page = by_title.get(target)
            props = (page or {}).get("pageprops", {})
            extract = re.sub(r"\s+", " ", (page or {}).get("extract", "")).strip()
            if not page or page.get("missing") or "disambiguation" in props or not props.get("wikibase_item") or len(extract) < 30:
                found[title] = None
                continue
            if len(extract) > EXCERPT_LIMIT:
                extract = extract[:EXCERPT_LIMIT].rsplit(" ", 1)[0] + "…"
            found[title] = {"qid": props["wikibase_item"], "title": page["title"], "lang": lang,
                            "url": page["fullurl"], "extract": extract}
    return found


def search(row: dict) -> str | None:
    data = form("https://pt.wikipedia.org/w/api.php", {
        "action": "query", "format": "json", "list": "search", "srlimit": "5",
        "srsearch": f"{row['name']} {row.get('profession', '')}"})
    wanted = set(norm(row["name"]).split())
    for hit in data["query"]["search"]:
        have = set(norm(hit["title"].split("(")[0]).split())
        if wanted and have and (wanted <= have or (have <= wanted and len(have) > 1)):
            return hit["title"]
    return None


def resolve() -> None:
    cache = read("articles.json")
    todo = rows()
    wanted = sorted({row["title"] for row in todo} - cache.keys())
    print(f"propostas {len(todo)}; títulos novos {len(wanted)}", flush=True)
    for start in range(0, len(wanted), 200):
        cache.update(pages("pt", wanted[start:start + 200]))
        write("articles.json", cache)
        print(f"  títulos {min(start + 200, len(wanted))}/{len(wanted)}", flush=True)
    second = read("second-chance.json")
    failed = [row for row in todo if cache.get(row["title"]) is None and f"{row['slug']}:{row['name']}" not in second]
    print(f"sem artigo: {len(failed)}; segunda tentativa", flush=True)
    for index, row in enumerate(failed, 1):
        key = f"{row['slug']}:{row['name']}"
        page = pages("pt", [row["name"]]).get(row["name"]) if row["name"] != row["title"] else None
        if page is None:
            title = search(row)
            page = pages("pt", [title]).get(title) if title else None
        if page is None and row.get("category") != "Animais":
            page = pages("en", [row["title"]]).get(row["title"])
        second[key] = page
        if index % 25 == 0 or index == len(failed):
            write("second-chance.json", second)
    status()


def article(row: dict, cache: dict, second: dict) -> dict | None:
    return cache.get(row["title"]) or second.get(f"{row['slug']}:{row['name']}")


def chunks(items: list, size: int):
    for start in range(0, len(items), size):
        yield items[start:start + size], start


def values(qids: list[str]) -> str:
    return " ".join(f"wd:{q}" for q in qids)


def year(text: str) -> int | None:
    match = re.match(r"^([+-]?\d+)-", text)
    return int(match.group(1)) if match else None


def empty() -> dict:
    return {"types": [], "gender": None, "citizen": [], "birthCountries": [], "birth": None, "death": None,
            "occ": [], "awards": [], "positions": [], "enTitle": None, "clubs": [], "taxon": None,
            "classes": [], "mass": None, "iucn": [], "posts": [], "parties": []}


def facts() -> None:
    articles, second = read("articles.json"), read("second-chance.json")
    wanted = {page["qid"] for row in rows() if (page := article(row, articles, second))}
    people = read("people2.json")
    todo = sorted(wanted - people.keys())
    print(f"itens novos a consultar: {len(todo)}", flush=True)
    for chunk, start in chunks(todo, 150):
        v = values(chunk)
        rec = {q: empty() for q in chunk}
        for r in sparql(f"SELECT ?i ?p ?v WHERE {{ VALUES ?i {{ {v} }} VALUES ?p {{ wdt:P31 wdt:P21 wdt:P27 }} ?i ?p ?v }}"):
            if r["p"] == "P31":
                rec[r["i"]]["types"].append(r["v"])
            elif r["p"] == "P21":
                rec[r["i"]]["gender"] = r["v"]
            elif r["p"] == "P27":
                rec[r["i"]]["citizen"].append(r["v"])
        for r in sparql(f"SELECT ?i ?b WHERE {{ VALUES ?i {{ {v} }} ?i wdt:P569 ?b }}"):
            y = year(r["b"])
            if y is not None:
                current = rec[r["i"]]["birth"]
                rec[r["i"]]["birth"] = y if current is None else min(current, y)
        for r in sparql(f"SELECT ?i ?d WHERE {{ VALUES ?i {{ {v} }} ?i wdt:P570 ?d }}"):
            y = year(r["d"])
            if y is not None:
                current = rec[r["i"]]["death"]
                rec[r["i"]]["death"] = y if current is None else min(current, y)
        for r in sparql(f"SELECT ?i ?c WHERE {{ VALUES ?i {{ {v} }} ?i wdt:P19/wdt:P17 ?c }}"):
            rec[r["i"]]["birthCountries"].append(r["c"])
        for prop, key in (("P106", "occ"), ("P166", "awards"), ("P413", "positions"), ("P39", "posts"), ("P102", "parties")):
            for r in sparql(f"SELECT ?i ?l WHERE {{ VALUES ?i {{ {v} }} ?i wdt:{prop} ?o . ?o rdfs:label ?l . FILTER(LANG(?l) = 'en') }}"):
                rec[r["i"]][key].append(r["l"].lower())
        for r in sparql(f"SELECT ?i ?t WHERE {{ VALUES ?i {{ {v} }} ?a schema:about ?i . ?a schema:isPartOf <https://en.wikipedia.org/> . ?a schema:name ?t }}"):
            rec[r["i"]]["enTitle"] = r["t"]
        for r in sparql(f"SELECT ?i ?c WHERE {{ VALUES ?i {{ {v} }} ?i p:P54/ps:P54 ?c }}"):
            rec[r["i"]]["clubs"].append(r["c"])
        for r in sparql(f"SELECT ?i ?n WHERE {{ VALUES ?i {{ {v} }} ?i wdt:P225 ?n }}"):
            rec[r["i"]]["taxon"] = r["n"]
        for r in sparql(f"SELECT ?i ?cn WHERE {{ VALUES ?i {{ {v} }} ?i wdt:P171+ ?c . ?c wdt:P105 wd:Q37517 ; wdt:P225 ?cn }}"):
            rec[r["i"]]["classes"].append(r["cn"])
        for r in sparql(f"SELECT ?i ?m WHERE {{ VALUES ?i {{ {v} }} ?i p:P2067/psn:P2067/wikibase:quantityAmount ?m }}"):
            rec[r["i"]]["mass"] = float(r["m"])
        for r in sparql(f"SELECT ?i ?s WHERE {{ VALUES ?i {{ {v} }} ?i wdt:P141 ?s }}"):
            rec[r["i"]]["iucn"].append(r["s"])
        people.update(rec)
        write("people2.json", people)
        print(f"  itens {min(start + 150, len(todo))}/{len(todo)}", flush=True)
    countries = {c for q in wanted for c in people.get(q, {}).get("citizen", [])}
    labels_pt = read("labels-pt.json")
    todo_countries = sorted(countries - labels_pt.keys())
    for chunk, _ in chunks(todo_countries, 150):
        for r in sparql(f"SELECT ?i ?l WHERE {{ VALUES ?i {{ {values(chunk)} }} ?i rdfs:label ?l . FILTER(LANG(?l) = 'pt') }}"):
            labels_pt[r["i"]] = r["l"]
    write("labels-pt.json", labels_pt)
    clubs = {c for q in wanted for c in people.get(q, {}).get("clubs", [])}
    info = read("club-info.json")
    todo = sorted(clubs - info.keys())
    print(f"clubes a consultar: {len(todo)}", flush=True)
    for chunk, start in chunks(todo, 150):
        v = values(chunk)
        rec = {c: {"label": "", "countries": [], "national": False} for c in chunk}
        for r in sparql(f"SELECT ?i ?c WHERE {{ VALUES ?i {{ {v} }} ?i wdt:P17 ?c }}"):
            rec[r["i"]]["countries"].append(r["c"])
        for r in sparql(f"SELECT ?i ?l WHERE {{ VALUES ?i {{ {v} }} ?i rdfs:label ?l . FILTER(LANG(?l) = 'en') }}"):
            rec[r["i"]]["label"] = r["l"]
        for r in sparql(f"SELECT DISTINCT ?i WHERE {{ VALUES ?i {{ {v} }} ?i wdt:P31/wdt:P279* wd:Q1194951 }}"):
            rec[r["i"]]["national"] = True
        info.update(rec)
        write("club-info.json", info)
        print(f"  clubes {min(start + 150, len(todo))}/{len(todo)}", flush=True)
    status()


def status() -> None:
    articles, second = read("articles.json"), read("second-chance.json")
    items = rows()
    by_slug: dict[str, list[int]] = {}
    for row in items:
        counter = by_slug.setdefault(row["slug"], [0, 0])
        counter[0] += 1
        counter[1] += article(row, articles, second) is not None
    for slug, (total, found) in sorted(by_slug.items()):
        print(f"{slug:22s} {total:4d} propostas, {found:4d} com artigo")
    print(f"TOTAL {len(items)} propostas, {sum(v[1] for v in by_slug.values())} com artigo; "
          f"fatos {len(read('people2.json'))}; clubes {len(read('club-info.json'))}")


if __name__ == "__main__":
    {"resolve": resolve, "facts": facts, "status": status}[sys.argv[1]]()
