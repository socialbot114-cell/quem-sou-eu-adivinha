#!/usr/bin/env python3
"""Ano de nascimento de quem já estava no jogo (catálogo sem a onda 1.4.0).

As perguntas "Nasceu antes de X?" da onda valem para categorias inteiras, mas as pessoas antigas só têm
os anos que o catálogo antigo usava. Cada pessoa recebe o ano de nascimento do Wikidata (P569) pelo artigo
que a fonte já indica (pessoas da expansão) ou pelo nome na Wikipédia em português (catálogo principal).

Conferência: todo sinal born_before_<ano> que a pessoa já tem precisa bater com o ano encontrado. Se não
bater, o artigo provavelmente é de outra pessoa e a pessoa fica de fora (vai para "conflicts").

Saída: docs/content/waves/v140/legacy-births.json (lido por wave140_build.py assemble).
Uso: python3 scripts/wave140_legacy.py
"""
import json
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import wave140_facts as f  # noqa: E402
import wave140_build as b  # noqa: E402

OUT = f.WAVE / "legacy-births.json"
CACHE = f.CACHE / "legacy-qids.json"
SOURCES = f.ROOT / "docs/content/character-sources.json"
BORN_RE = re.compile(r"^born_before_(\d{4})$")


def title_of(person: dict, sources: dict) -> tuple[str, str] | None:
    item = sources.get(person["id"])
    if item and item.get("sourceURL"):
        lang = "en" if "en.wikipedia.org" in item["sourceURL"] else "pt"
        return lang, item.get("sourceTitle") or item["name"]
    return "pt", person["name"]


def main() -> None:
    sources = {item["id"]: item for item in json.loads(SOURCES.read_text(encoding="utf-8"))["items"]}
    people = [p for p in b.base_catalog()[0] if set(p["categories"]) != {"Animais"}]
    print(f"pessoas do catálogo atual (sem animais): {len(people)}")

    wanted: dict[str, list[tuple[dict, str]]] = defaultdict(list)
    for person in people:
        if all(f"born_before_{y}" in person["attributes"] for y in b.BIRTH_YEARS):
            continue
        target = title_of(person, sources)
        if target:
            lang, title = target
            wanted[lang].append((person, title))
    print("a resolver:", {lang: len(items) for lang, items in wanted.items()})

    cache = json.loads(CACHE.read_text(encoding="utf-8")) if CACHE.is_file() else {}
    qid_of: dict[str, str | None] = {}
    for lang, items in wanted.items():
        titles = sorted({title for _, title in items if f"{lang}:{title}" not in cache})
        if titles:
            found = f.pages(lang, titles)
            for title in titles:
                page = found.get(title)
                cache[f"{lang}:{title}"] = page["qid"] if page else None
        for person, title in items:
            qid_of[person["id"]] = cache.get(f"{lang}:{title}")
    CACHE.write_text(json.dumps(cache, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")

    qids = sorted({q for q in qid_of.values() if q})
    years: dict[str, set[int]] = defaultdict(set)
    for chunk, _ in f.chunks(qids, 150):
        for row in f.sparql(f"SELECT ?i ?b WHERE {{ VALUES ?i {{ {f.values(chunk)} }} ?i wdt:P569 ?b }}"):
            y = f.year(row["b"])
            if y is not None:
                years[row["i"]].add(y)

    accepted: dict[str, dict] = {}
    unresolved, conflicts, ambiguous = [], [], []
    for person in people:
        if all(f"born_before_{y}" in person["attributes"] for y in b.BIRTH_YEARS):
            continue
        qid = qid_of.get(person["id"])
        if not qid or not years.get(qid):
            unresolved.append(person["id"])
            continue
        if len(years[qid]) > 1:
            ambiguous.append(person["id"])
            continue
        birth = next(iter(years[qid]))
        checks = [(a, int(v)) for a, v in person["attributes"].items() if BORN_RE.match(a)]
        wrong = [a for a, v in checks if v != int(birth < int(BORN_RE.match(a).group(1)))]
        if wrong:
            conflicts.append({"id": person["id"], "qid": qid, "birth": birth, "wrong": wrong})
            continue
        accepted[person["id"]] = {"birth": birth, "qid": qid, "checked": len(checks)}

    unchecked = [pid for pid, info in accepted.items() if info["checked"] == 0]
    OUT.write_text(json.dumps({"people": accepted, "unresolved": unresolved, "ambiguous": ambiguous,
                               "conflicts": conflicts}, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"aceitos: {len(accepted)} (sem sinal para conferir: {len(unchecked)}) | sem QID/ano: {len(unresolved)} | "
          f"anos ambíguos: {len(ambiguous)} | conflitos: {len(conflicts)}")
    print("conflitos (amostra):", conflicts[:6])
    print("sem resolução (amostra):", unresolved[:12])
    print("por categoria (aceitos):", dict(Counter(c for p in people if p["id"] in accepted for c in p["categories"])))


if __name__ == "__main__":
    main()
