#!/usr/bin/env python3
"""Propostas a partir da demanda real: pessoas mais lidas na Wikipédia em português (12 meses) que ainda não estão no jogo.

Entrada: docs/content/waves/v140/demanda-pt-ranking.json, lista de [qid, título pt, visitas, meses no top 1000, já no jogo, brasileiro, ocupações (pt)].
Saída: docs/content/waves/v140/demanda-pt.jsonl (slug demanda-pt). A categoria vem da ocupação em português; quem tem
crime, conteúdo adulto ou escândalo como característica principal fica de fora (política do projeto).
Os fatos (sexo, nascimento, morte, nacionalidade, prêmios, clubes) vêm do Wikidata, no integrador.
"""
from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).parents[1]
WAVE = ROOT / "docs/content/waves/v140"
RANKING = WAVE / "demanda-pt-ranking.json"
OUT = WAVE / "demanda-pt.jsonl"
BLOCK_OCC = re.compile(r"criminos|assassino|terrorista|pornô|pornográfico|estuprador|traficante|golpista|fraudador|"
                       r"espião|sequestrador|serial|condenado|pedófilo|financista|guerrilheiro|ditador")
BLOCK_TITLES = {"Jeffrey Epstein", "Ghislaine Maxwell", "Adolf Hitler", "Hermann Göring", "Maníaco do Parque",
                "Jeffrey Dahmer", "Ted Kaczynski", "Kid Bengala", "Mia Khalifa", "Pablo Escobar", "Lampião (cangaceiro)",
                "Daniel Vorcaro", "Lizzie Borden", "Heinrich Himmler", "Joseph Goebbels", "Benito Mussolini",
                "Ali Khamenei", "Vladimir Putin", "Kim Jong-un", "Augusto Pinochet", "Ghislaine Maxwell"}
RULES = [
    ("Futebol", r"futebol"),
    ("Outros esportes", r"basquete|tênis|tenista|automobilismo|piloto|atleta|nadador|boxeador|lutador|judoca|ginast|vôlei|"
                        r"surfista|skatista|golfista|ciclista|esgrimista|atletismo|corredor|saltador|esquiador|rugby|beisebol|"
                        r"hóquei|handebol|jogador de futebol americano|handebolista|karatê|taekwondo|esportista|mma"),
    ("Políticos", r"político|estadista|primeiro-ministro|presidente d|governador|senador|deputado|prefeito|ministro d|diplomata|"
                  r"chanceler|rei de|monarca|líder político"),
    ("Moda e reality", r"modelo|estilista|designer de moda|\bmiss\b|reality"),
    ("Criadores digitais", r"youtuber|influenciador|streamer|blogueiro|criador de conteúdo|tiktoker|vlogger|podcaster|"
                           r"influenciadora|comediante de internet"),
    ("Música internacional", r"cantor|cantora|músico|compositor|rapper|guitarrista|baterista|pianista|\bdj\b|vocalista|"
                             r"produtor musical|musicista|violinista|maestro|cantor-compositor"),
    ("Cinema e TV", r"ator|atriz|cineasta|diretor de cinema|roteirista|dublador"),
    ("TV e novelas", r"apresentador|apresentadora|jornalista|humorista|radialista|locutor|âncora|telejornal"),
    ("Tecnologia e negócios", r"empresário|empresária|investidor|empreendedor|executivo|fundador|bilionário|"
                              r"programador|cofundador|magnata|economista|engenheiro"),
    ("História", r"filósofo|pintor|escultor|santo|papa|profeta|explorador|navegador|revolucionário|inventor|"
                 r"escritor|escritora|poeta|cientista|físico|matemático|astrônomo|químico|biólogo|naturalista"),
]


def category(occupations: str, birth: int | None) -> str:
    text = occupations.lower()
    for name, pattern in RULES:
        if re.search(pattern, text):
            if name == "História" and birth is not None and birth > 1900:
                return "Personalidades mundiais"
            return name
    return "Personalidades mundiais"


def main() -> None:
    ranking = json.loads(RANKING.read_text(encoding="utf-8"))
    rows = []
    skipped = {"já está no jogo": 0, "bloqueado": 0}
    for qid, title, views, months, in_game, brazilian, occupations in ranking:
        if in_game:
            skipped["já está no jogo"] += 1
            continue
        name = re.sub(r"\s*\(.*?\)\s*$", "", title).replace("_", " ").strip()
        if title in BLOCK_TITLES or name in BLOCK_TITLES or BLOCK_OCC.search((occupations or "").lower()):
            skipped["bloqueado"] += 1
            continue
        occ_parts = [part.strip() for part in (occupations or "").split("|") if part.strip()][:2]
        profession = " e ".join(occ_parts)
        profession = profession[:1].upper() + profession[1:] if profession else "Personalidade"
        cat = category(occupations or "", None)
        rows.append({"name": name, "title": title.replace("_", " "), "category": cat, "profession": profession,
                     "country": "", "gender": "", "birth": None, "alive": 1, "yes": [], "auto": True,
                     "demand": views, "qid": qid})
    rows.sort(key=lambda r: -r["demand"])
    with OUT.open("w", encoding="utf-8") as handle:
        for row in rows:
            handle.write(json.dumps(row, ensure_ascii=False) + "\n")
    counts = {}
    for row in rows:
        counts[row["category"]] = counts.get(row["category"], 0) + 1
    print(f"propostas: {len(rows)} -> {OUT.name}; descartadas: {skipped}")
    print("por categoria:", dict(sorted(counts.items(), key=lambda kv: -kv[1])))


if __name__ == "__main__":
    main()
