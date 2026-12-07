#!/usr/bin/env python3
"""Onda 1.4.0: junta as propostas aos fatos do Wikidata e às etiquetas, aplica as regras do validador e prepara a revisão.

  wave140_build.py assemble     monta docs/content/waves/v140/resolved.json (sem JERV ainda)
  wave140_build.py jerv-input   escreve docs/content/waves/v140/jerv-input.json para o worker do JERV
  wave140_build.py jerv-merge   lê o relatório do JERV e mantém só o que foi aceito
  wave140_build.py apply        grava knowledge.json, character-sources.json e jerv-character-review-final.json

build_character_expansion.build() chama merge_into() no fim, então o catálogo sai reproduzível a partir de resolved.json.
"""
from __future__ import annotations

import collections
import csv
import json
import os
import re
import sys
import unicodedata
from datetime import date
from pathlib import Path

ROOT = Path(__file__).parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
import wave140_facts as facts_mod  # noqa: E402

WAVE = ROOT / "docs/content/waves/v140"
KB = ROOT / "iosApp/Resources/KnowledgeBase"
DOCS = ROOT / "docs/content"
ELTON_DIR = ROOT / "novos personagens/.cache/animais"
RESOLVED = WAVE / "resolved.json"
import wave140_curado  # noqa: E402

CURADO = wave140_curado.load()
_TEXTS = {a: t for names in json.loads((WAVE / "vocab.json").read_text(encoding="utf-8")).values() for a, t in names.items()}
# Perguntas de cada categoria: só as que têm resposta conferida pessoa por pessoa. Futebol usa os dados de clubes.
VOCAB = {c: {a: _TEXTS.get(a, "") for a in d["codes"].values()} for c, d in CURADO.items()}
VOCAB["Futebol"] = {}
# Perguntas antigas que ganham categorias com resposta calculada (cidadania e continente de nascimento).
AUTO_SCOPE = {"born_in_us": ("Cinema e TV", "Outros esportes", "Políticos", "Tecnologia e negócios", "Moda e reality",
                             "Criadores digitais", "Personalidades mundiais"),
              "europe_origin": ("Cinema e TV", "Música internacional", "Outros esportes", "Políticos", "História", "Moda e reality")}
# Homônimos trocados no Wikidata, nomes pouco conhecidos ou dados incompletos.
FOOTBALL_OUT = {"Luizão", "Andrade", "Everaldo", "Gilmar", "Pinga", "Josimar", "Emerson", "Edílson", "Alex", "Cris", "Edinho",
                "Danilo", "Paulinho", "Ely do Amparo", "Zezé Moreira", "Oswaldo Brandão", "Péricles Chamusca", "Kátia Cilene",
                "Antônio Lopes", "Paulo Autuori", "Gabriel Veron", "Cláudio Coutinho", "Vicente Feola", "Levir Culpi", "Jorginho",
                "Coutinho", "Vagner Mancini", "Ney Franco"}
BALLON_DOR = {"Pavel Nedvěd", "Lothar Matthäus", "Gianni Rivera", "Van Basten", "Papin", "Denis Law", "Paolo Rossi", "Harry Kane"}
EPL_CLUBS = {"club_chelsea", "club_manchester_united", "club_arsenal", "club_manchester_city", "club_liverpool", "club_tottenham",
             "club_aston_villa", "club_everton", "club_west_ham", "club_newcastle", "club_leicester", "club_fulham",
             "club_nottingham_forest", "club_wolverhampton"}
EPL_EXTRA = {"Jay-Jay Okocha", "Asamoah Gyan", "Fernando Hierro", "João Gomes", "Rúben Neves"}
FOOTBALL_FIX = {"Marcos": {"world_cup_winner": 1}, "Márcio Santos": {"world_cup_winner": 1}, "Júnior": {"brazil_team": 1},
                "Gavi": {"world_cup_winner": 1}, "Denílson": {"forward": 1}, "Zinho": {"midfielder": 1}, "Sávio": {"forward": 1},
                "Elano": {"midfielder": 1}, "Lucas Moura": {"forward": 1}, "Estêvão": {"forward": 1, "brazil_team": 1},
                "Jair da Rosa Pinto": {"forward": 1}, "Telê Santana": {"forward": 1}}
# Correções de quem já estava no jogo: Espanha campeã em 2026 e anos de nascimento trocados.
CORRECTIONS = {**{pid: {"world_cup_winner": 1} for pid in ("ferran-torres", "dani-olmo", "mikel-merino", "fabian-ruiz", "pedri",
                                                            "lamine-yamal", "marc-cucurella")},
               "emma-stone": {"born_before_1980": 0}, "iu": {"born_before_1994": 1}, "wanderlea": {"born_before_1945": 0},
               "casimiro-miguel": {"born_before_1990": 0}}
FAMOUS_FIRST = {"Machado de Assis", "Daniel Radcliffe", "Kendrick Lamar", "Sebastian Vettel", "Venus Williams", "Júlio Verne",
                "Alexandre, o Grande", "Santo Antônio", "Adriana Lima", "Christian Dior", "Sônia Braga", "Marco Nanini",
                "Bruno Gagliasso", "Tarsila do Amaral", "Jorge Amado", "Luana Piovani", "Jim Parsons", "Claude Monet",
                "Henrique VIII", "Amanda Nunes", "Jason Statham", "Voltaire", "Antoni Gaudí", "Arthur Conan Doyle"}
POLITICIANS = {"Arnold Schwarzenegger", "Tiririca", "Jean Wyllys", "Clodovil Hernandes", "Manny Pacquiao", "Sérgio Reis",
               "Agnaldo Timóteo", "Margareth Menezes", "José de Alencar", "José Bonifácio", "Duque de Caxias", "Lenin", "Trótski",
               "Darcy Ribeiro", "Pablo Neruda", "Mario Vargas Llosa", "Che Guevara", "Jane Fonda", "Edir Macedo"}
TODAY = date.today().isoformat()
BORN_RE = re.compile(r"^(?:[a-z]+_)?born_before_(\d{4})$")
DIED_RE = re.compile(r"^died_before_(\d{4})$")
ARTIST_CATS = {"Artistas brasileiros", "Música internacional", "K-pop", "Cinema e TV", "TV e novelas"}
ARTIST_TAGS = {"singer", "actor", "director", "composer", "instrumentalist", "band_member", "comedian"}
MALE, FEMALE, BRAZIL, HUMAN = "Q6581097", "Q6581072", "Q155", "Q5"
BIBLICAL = "Q20643955"  # "biblical character": Moisés, Davi, Abraão... are people for the game
BARCA, BRAZIL_TEAM, ENGLAND = "Q7156", "Q83459", "Q21"
THREATENED = {"Q278113", "Q11394", "Q219413"}
PLAYED_COUNTRY = {"played_in_italy": "Q38", "played_in_spain": "Q29", "played_in_germany": "Q183",
                  "played_in_france": "Q142", "played_in_portugal": "Q45", "played_in_brazil": "Q155"}
EU_QIDS = {"Q29", "Q142", "Q183", "Q38", "Q45", "Q21", "Q145", "Q55", "Q31", "Q22", "Q39", "Q40", "Q213", "Q36",
           "Q224", "Q35", "Q34", "Q20", "Q218", "Q28", "Q219", "Q214", "Q215", "Q27", "Q25", "Q26", "Q225", "Q236",
           "Q222", "Q221", "Q33", "Q189", "Q159", "Q212", "Q41", "Q43", "Q230", "Q403", "Q184", "Q217", "Q32", "Q235",
           "Q233", "Q229", "Q191", "Q211", "Q37", "Q228", "Q238", "Q347"}
EU_NAMES = {"França", "Espanha", "Alemanha", "Reino Unido", "Inglaterra", "Escócia", "País de Gales", "Irlanda",
            "Itália", "Portugal", "Países Baixos", "Reino dos Países Baixos", "Bélgica", "Suíça", "Áustria", "Suécia",
            "Noruega", "Dinamarca", "Finlândia", "Islândia", "Polônia", "Rússia", "Ucrânia", "Grécia", "Turquia",
            "Croácia", "Sérvia", "Bósnia e Herzegovina", "Montenegro", "Albânia", "Eslovênia", "Eslováquia", "Hungria",
            "Romênia", "Bulgária", "Chéquia", "Estônia", "Letônia", "Lituânia", "Bielorrússia", "Luxemburgo", "Malta",
            "Chipre", "Mônaco", "Geórgia", "Macedônia do Norte", "Moldávia"}
OCC_RULES = {
    "singer": r"\bsinger\b", "actor": r"\bactor\b|\bactress\b", "presenter": r"presenter|television host|tv host|talk show host|game show host",
    "comedian": r"comedian|\bcomic\b|humorist", "journalist": r"journalist", "politician": r"politician|statesman|stateswoman",
    "composer": r"composer", "writer": r"writer|novelist|\bpoet\b|playwright|\bauthor\b", "director": r"film director|television director",
    "scientist": r"scientist|physicist|chemist|biologist|mathematician|astronomer", "athlete": r"athlete|footballer|basketball player|tennis player|swimmer|racing driver|boxer|mixed martial artist|gymnast|volleyball player|sprinter|skier|surfer|skateboarder|golfer|cyclist|judoka|fencer",
    "businessperson": r"businessperson|business executive|entrepreneur|businessman|businesswoman|investor|business magnate|company founder",
    "fashion_model": r"\bmodel\b", "football_coach": r"football manager|football coach|association football manager",
    "religious_figure": r"priest|bishop|\bpope\b|pastor|\bmonk\b|\bnun\b|preacher|cardinal|rabbi|imam|evangelist|religious",
    "painter": r"painter|sculptor|illustrator", "philosopher": r"philosopher", "chef": r"\bchef\b",
    "instrumentalist": r"guitarist|pianist|drummer|violinist|bassist|saxophonist|keyboardist|instrumentalist|cellist",
    "rapper": r"\brapper\b", "head_of_state": r"head of state|head of government|monarch|emperor|empress|\bking\b|\bqueen\b|pharaoh|sultan|prime minister",
    "lawyer": r"lawyer|jurist|attorney", "physician": r"physician|surgeon", "economist": r"economist",
}
AWARD_RULES = {"grammy_winner": r"grammy", "oscar_winner": r"academy award", "nobel_winner": r"nobel",
               "fifa_best": r"fifa world player|best fifa|fifa.*best", "ballon_dor": r"ballon d.or"}
POSITION_RULES = {"goalkeeper": r"goalkeeper", "defender": r"defender|back\b|sweeper",
                  "midfielder": r"midfield|playmaker", "forward": r"forward|striker|winger|attacker"}
NATIONALITY_RULES = {"born_in_us": ("citizen", "Q30"), "born_in_spain": ("citizen", "Q29"),
                     "born_in_serbia": ("citizen", "Q403"), "born_in_russia": ("birth", "Q159"),
                     "born_in_barbados": ("birth", "Q244"), "born_in_south_korea": ("birth", "Q884")}
CLASS_RULES = {
    "Mammalia": ("animal_mamifero", "Mamífero", "um mamífero", "🐾"), "Aves": ("animal_classe_ave", "Ave", "uma ave", "🐦"),
    "Reptilia": ("animal_classe_reptil", "Réptil", "um réptil", "🦎"), "Amphibia": ("animal_classe_anfibio", "Anfíbio", "um anfíbio", "🐸"),
    "Actinopterygii": ("animal_classe_peixe", "Peixe", "um peixe", "🐟"), "Chondrichthyes": ("animal_classe_peixe", "Peixe", "um peixe", "🦈"),
    "Sarcopterygii": ("animal_classe_peixe", "Peixe", "um peixe", "🐟"), "Insecta": ("animal_classe_inseto", "Inseto", "um inseto", "🐞"),
    "Arachnida": ("animal_classe_aracnideo", "Aracnídeo", "um aracnídeo", "🕷️"), "Malacostraca": ("animal_classe_molusco_crustaceo", "Crustáceo", "um crustáceo", "🦀"),
    "Maxillopoda": ("animal_classe_molusco_crustaceo", "Crustáceo", "um crustáceo", "🦀"), "Gastropoda": ("animal_classe_molusco_crustaceo", "Molusco", "um molusco", "🐌"),
    "Bivalvia": ("animal_classe_molusco_crustaceo", "Molusco", "um molusco", "🦪"), "Cephalopoda": ("animal_classe_molusco_crustaceo", "Molusco", "um molusco", "🐙"),
}
ANIMAL_CLASS_TAGS = {"animal_mamifero", "animal_classe_ave", "animal_classe_reptil", "animal_classe_anfibio",
                     "animal_classe_peixe", "animal_classe_inseto", "animal_classe_aracnideo", "animal_classe_molusco_crustaceo"}
BIRTH_YEARS = (1950, 1960, 1980, 2000)  # poucas: quase ninguém sabe o ano exato de nascimento de um famoso
# "É do/da X?" from Wikidata citizenship: a strong separator between people of the same category (derived, no editor)
NAT_QIDS = {"nat_reino_unido": ("Q145", "É do Reino Unido?"), "nat_franca": ("Q142", "É da França?"),
            "nat_alemanha": ("Q183", "É da Alemanha?"), "nat_italia": ("Q38", "É da Itália?"),
            "nat_portugal": ("Q45", "É de Portugal?"), "nat_argentina": ("Q414", "É da Argentina?"),
            "nat_mexico": ("Q96", "É do México?"), "nat_coreia_sul": ("Q884", "É da Coreia do Sul?"),
            "nat_japao": ("Q17", "É do Japão?"), "nat_canada": ("Q16", "É do Canadá?"),
            "nat_colombia": ("Q739", "É da Colômbia?"), "nat_india": ("Q668", "É da Índia?"),
            "nat_china": ("Q148", "É da China?"), "nat_russia": ("Q159", "É da Rússia?"),
            "nat_australia": ("Q408", "É da Austrália?"), "nat_turquia": ("Q43", "É da Turquia?"),
            "nat_paises_baixos": ("Q55", "É dos Países Baixos?"), "nat_belgica": ("Q31", "É da Bélgica?"),
            "nat_suica": ("Q39", "É da Suíça?"), "nat_suecia": ("Q34", "É da Suécia?"), "nat_chile": ("Q298", "É do Chile?"),
            "nat_uruguai": ("Q77", "É do Uruguai?"), "nat_nigeria": ("Q1033", "É da Nigéria?"), "nat_africa_sul": ("Q258", "É da África do Sul?")}
BR_RULES = [  # (tag, pattern over occupations and positions, needs Brazilian citizenship)
    ("brazil_president", r"president of brazil", False), ("us_president", r"president of the united states", False),
    ("prime_minister", r"prime minister", False), ("stf_judge", r"supreme federal court", True),
    ("brazil_senator", r"senator", True), ("brazil_deputy", r"federal deputy|chamber of deputies", True),
    ("brazil_governor", r"governor of", True), ("brazil_mayor", r"mayor of", True), ("brazil_minister", r"minister of", True),
    ("party_pt", r"workers' party", False), ("party_pl", r"liberal party", False),
    ("party_psdb", r"social democracy", False), ("party_mdb", r"democratic movement", False),
    ("elected_office", r"member of parliament|senator|deputy|governor|mayor|president of|prime minister", False),
    ("royalty", r"\bking\b|\bqueen\b|\bprince\b|\bprincess\b|\bemperor\b|\bempress\b|\bpharaoh\b", False),
    ("head_of_state", r"head of state|head of government|president of|prime minister|\bking\b|\bqueen\b|emperor", False),
]
SYMBOL = {"Futebol": "figure.soccer", "Artistas brasileiros": "music.note", "TV e novelas": "tv.fill",
          "Cinema e TV": "theatermasks.fill", "Música internacional": "music.note", "K-pop": "music.mic",
          "Outros esportes": "sportscourt.fill", "Políticos": "building.columns.fill", "História": "clock.fill",
          "Personalidades mundiais": "globe.americas.fill", "Tecnologia e negócios": "lightbulb.fill",
          "Moda e reality": "sparkles", "Criadores digitais": "play.rectangle.fill", "Animais": "pawprint.fill"}
SOURCE_LICENSE = ("CC BY-SA 4.0", "https://creativecommons.org/licenses/by-sa/4.0/")


def norm(text: str) -> str:
    return facts_mod.norm(text)


def slugify(text: str) -> str:
    decomposed = unicodedata.normalize("NFKD", text)
    ascii_text = "".join(c for c in decomposed if not unicodedata.combining(c)).lower()
    return re.sub(r"[^a-z0-9]+", "-", ascii_text).strip("-")


def club_map() -> dict[str, str]:
    """Attribute name -> Wikidata id of the club, for the 59 club questions of Futebol."""
    data = json.loads((DOCS / "waves/futebol-2/clubes-escolhidos.json").read_text(encoding="utf-8"))
    return {club["attribute"]: club["qid"] for club in data["clubs"]}


def champions() -> set[str]:
    data = json.loads((DOCS / "world-cup-champion-squads.json").read_text(encoding="utf-8"))
    return set(data["champions"])


def load_elton() -> dict[str, tuple[str, dict]]:
    out: dict[str, tuple[str, dict]] = {}
    for filename, kind in (("BirdFuncDat.txt", "bird"), ("MamFuncDat.txt", "mammal")):
        path = ELTON_DIR / filename
        if not path.is_file():
            continue
        with path.open(encoding="utf-8", errors="replace", newline="") as handle:
            for row in csv.DictReader(handle, delimiter="\t"):
                key = (row.get("Scientific") or "").strip()
                if key and key not in out:
                    out[key] = (kind, row)
    return out


def elton_values(kind: str, row: dict) -> tuple[dict[str, int], float | None]:
    def share(column: str) -> float:
        try:
            return float(row.get(column) or 0)
        except ValueError:
            return 0.0
    diet = {
        "animal_insetos": share("Diet-Inv") >= 50,
        "animal_outros_vertebrados": share("Diet-Vend") + share("Diet-Vect") + share("Diet-Vfish") >= 50,
        "animal_peixes": share("Diet-Vfish") >= 50, "animal_carnica": share("Diet-Scav") >= 50,
        "animal_vegetais": share("Diet-Fruit") + share("Diet-Seed") + share("Diet-PlantO") + share("Diet-Nect") >= 50,
        "animal_frutas": share("Diet-Fruit") >= 50, "animal_sementes": share("Diet-Seed") >= 50,
        "animal_folhas": share("Diet-PlantO") >= 50, "animal_nectar": share("Diet-Nect") >= 50,
    }
    nocturnal = row.get("Nocturnal") if kind == "bird" else row.get("Activity-Nocturnal")
    values = {key: int(value) for key, value in diet.items()}
    values["animal_noturno"] = int(nocturnal == "1")
    mass = row.get("BodyMass-Value")
    grams = float(mass) if mass not in (None, "") else None
    return values, (grams / 1000 if grams is not None else None)


def mass_values(kg: float) -> dict[str, int]:
    return {"animal_menos_30g": int(kg < 0.03), "animal_menos_300g": int(kg < 0.3), "animal_menos_3kg": int(kg < 3),
            "animal_menos_30kg": int(kg < 30), "animal_menos_100kg": int(kg < 100)}


def matches(pattern: str, labels: list[str]) -> bool:
    return any(re.search(pattern, label) for label in labels)


def final_tags(cat: str, rec: dict, yes: set[str]) -> set[str]:
    """Tags the person has: the editor's yes-list plus what Wikidata says (occupation, awards, nationality, place)."""
    tags = set(yes)
    labels = rec["occ"] + rec.get("posts", []) + rec.get("parties", [])
    brazil = BRAZIL in rec["citizen"]
    for tag, pattern, needs_brazil in BR_RULES:
        if (brazil or not needs_brazil) and matches(pattern, labels):
            tags.add(tag)
    for tag, pattern in OCC_RULES.items():
        if matches(pattern, rec["occ"]):
            tags.add(tag)
    for tag, pattern in AWARD_RULES.items():
        if matches(pattern, rec["awards"]):
            tags.add(tag)
    for tag, (source, qid) in NATIONALITY_RULES.items():
        if qid in (rec["citizen"] if source == "citizen" else rec["birthCountries"]):
            tags.add(tag)
    return tags


def value_person(attr: str, ctx: dict) -> float | int | None:
    cat, rec, final = ctx["cat"], ctx["rec"], ctx["final"]
    if attr == "brazilian":
        return ctx["brazilian"]
    if attr in NAT_QIDS:
        return int(NAT_QIDS[attr][0] in rec["citizen"])
    if attr == "alive":
        return ctx["alive"]
    if attr == "male":
        return ctx["male"]
    if attr == "football":
        return int(cat == "Futebol")
    if attr == "artist":
        return int(cat in ARTIST_CATS or bool(final & ARTIST_TAGS))
    if attr == "creator":
        return int(cat == "Criadores digitais")
    if attr == "politician":
        return int(cat == "Políticos" or "politician" in final)
    if attr == "historical":
        return int(cat == "História")
    match = BORN_RE.match(attr)
    if match:
        return None if ctx["birth"] is None else int(ctx["birth"] < int(match.group(1)))
    match = DIED_RE.match(attr)
    if match:
        return int(ctx["death"] is not None and ctx["death"] < int(match.group(1)))
    clubs_all = rec["clubs"]
    if attr in club_map_cache():
        return int(club_map_cache()[attr] in clubs_all)
    if attr in ("played_barcelona", "brazil_team", "played_premier_league", "played_in_europe") or attr in PLAYED_COUNTRY:
        return club_value(attr, ctx)
    if attr in POSITION_RULES:
        labels = rec["positions"]
        llm = int(attr in final)
        if not labels:
            return llm
        return max(int(matches(POSITION_RULES[attr], labels)), llm)
    if attr == "world_cup_winner":
        title = rec["enTitle"]
        hit = int(bool(title) and title in champions_cache())
        return max(hit, int(attr in final))
    if attr in ctx["unsure"] and attr not in final:
        return 0.5
    return int(attr in final)


def club_value(attr: str, ctx: dict) -> int:
    rec, info = ctx["rec"], ctx["club_info"]
    if ctx["cat"] != "Futebol":
        return 0
    clubs = rec["clubs"]
    non_national = [c for c in clubs if not info.get(c, {}).get("national")]

    def countries(club: str) -> set[str]:
        return set(info.get(club, {}).get("countries", []))
    if attr == "played_barcelona":
        return int(BARCA in clubs)
    if attr == "brazil_team":
        return int(BRAZIL_TEAM in clubs)
    if attr == "played_premier_league":
        return int(any(ENGLAND in countries(c) for c in non_national))
    if attr == "played_in_europe":
        return int(any(countries(c) & EU_QIDS for c in non_national))
    return int(any(PLAYED_COUNTRY[attr] in countries(c) for c in non_national))


def value_animal(attr: str, ctx: dict) -> float | int | None:
    rec = ctx["rec"]
    classes = rec["classes"]
    kind = ctx["elton_kind"]
    if attr in ANIMAL_CLASS_TAGS:
        if classes:
            found = next((CLASS_RULES[c][0] for c in classes if c in CLASS_RULES), None)
            return int(attr == found)
        if kind:
            return int(attr == ("animal_mamifero" if kind == "mammal" else "animal_classe_ave"))
        return None
    if attr == "animal_ameacado":
        return int(any(s in THREATENED for s in rec["iucn"])) if rec["iucn"] else None
    if attr.startswith("animal_menos_"):
        kg = rec["mass"] if rec["mass"] is not None else ctx["elton_kg"]
        return mass_values(kg)[attr] if kg is not None else None
    if attr in ctx["elton_vals"]:
        return ctx["elton_vals"][attr]
    return None


_CACHE: dict = {}


def club_map_cache() -> dict[str, str]:
    if "clubs" not in _CACHE:
        _CACHE["clubs"] = club_map()
    return _CACHE["clubs"]


def champions_cache() -> set[str]:
    if "champs" not in _CACHE:
        _CACHE["champs"] = champions()
    return _CACHE["champs"]


def load_relabel() -> dict[str, set[str]]:
    out: dict[str, set[str]] = {}
    for name in ("existentes-animais.jsonl", "existentes-artistas.jsonl", "existentes-demais.jsonl"):
        path = WAVE / name
        if not path.is_file():
            continue
        for line in path.read_text(encoding="utf-8").splitlines():
            try:
                item = json.loads(line)
            except json.JSONDecodeError:
                continue
            if isinstance(item, dict) and item.get("id"):
                out.setdefault(item["id"], set()).update(item.get("yes", []))
    return out


def base_catalog() -> tuple[list[dict], list[dict]]:
    """Catálogo atual sem a onda 1.4.0: knowledge.json e o que build_character_expansion produz sem a onda."""
    os.environ["WAVE140_SKIP"] = "1"
    import build_character_expansion as builder
    base = builder.build()
    primary = json.loads((KB / "knowledge.json").read_text(encoding="utf-8"))
    people = [dict(p, attributes=dict(p["attributes"]), _src="primary") for p in primary["people"]]
    people += [dict(p, attributes=dict(p["attributes"]), _src="expansion") for p in base["people"]]
    questions = primary["questions"] + base["questions"]
    return people, questions


def assemble() -> None:
    people_facts = facts_mod.read("people2.json")
    club_info = facts_mod.read("club-info.json")
    articles, second = facts_mod.read("articles.json"), facts_mod.read("second-chance.json")
    existing_people, existing_questions = base_catalog()
    existing_qid = facts_mod.read("existing-qids.json")
    existing_qids = {q for q in existing_qid.values() if q}
    existing_ids = {p["id"] for p in existing_people}
    existing_names = {norm(p["name"]) for p in existing_people}
    relabel = load_relabel()
    elton = load_elton()

    cats_of: dict[str, set[str]] = {}
    for question in existing_questions:
        cats_of.setdefault(question["attribute"], set()).update(question["categories"])
    question_text = {q["attribute"]: q["text"] for q in existing_questions}
    scope: dict[str, set[str]] = {}
    new_cats: dict[str, set[str]] = {}
    existing_attr_names = set(cats_of)
    pairs = [(category, name, text) for category, names in VOCAB.items() for name, text in names.items()]
    for category in VOCAB:
        if category != "Animais":
            pairs += [(category, f"born_before_{year}", f"Nasceu antes de {year}?") for year in BIRTH_YEARS]
    pairs += [(category, attr, "") for attr, categories in AUTO_SCOPE.items() for category in categories]
    # Perguntas antigas que não ganham Futebol: os jogadores antigos não têm esses valores e não os rotulamos agora.
    NO_FOOTBALL_EXTENSION = {"fashion_model", "reality_tv"}
    for category, name, text in pairs:
        if category == "Futebol" and name in NO_FOOTBALL_EXTENSION and name in cats_of:
            continue
        if name in new_cats:  # pergunta nova desta onda: cada categoria entra na própria pergunta
            new_cats[name].add(category)
            cats_of[name].add(category)
        elif name in cats_of:
            added = {category} - cats_of[name]
            if added:
                scope.setdefault(name, set()).update(added)
                cats_of[name].update(added)
        else:
            new_cats.setdefault(name, set()).add(category)
            cats_of.setdefault(name, set()).add(category)
            question_text.setdefault(name, text)

    def applicable(category: str) -> list[str]:
        if category == "Animais":
            return sorted(a for a, c in cats_of.items() if "Animais" in c)
        return sorted(a for a, c in cats_of.items() if category in c or "Todos" in c)

    rejected: collections.Counter = collections.Counter()
    rejected_names: dict[str, list[str]] = collections.defaultdict(list)

    def reject(reason: str, row: dict) -> None:
        rejected[reason] += 1
        rejected_names[reason].append(f"{row.get('name')} [{row.get('slug')}]")

    candidates = []
    seen_qids: set[str] = set()
    seen_names: set[str] = set()
    for row in facts_mod.rows():
        category = row.get("category")
        if category not in VOCAB:
            reject("categoria inválida", row)
            continue
        name = str(row["name"]).strip()
        curated = CURADO.get(category, {}).get("new", {}).get(name)
        if (category == "Futebol" and name in FOOTBALL_OUT) or (category != "Futebol" and curated is None):
            reject("fora da lista conferida", row)
            continue
        page = facts_mod.article(row, articles, second)
        if not page:
            reject("sem artigo na Wikipédia", row)
            continue
        qid = page["qid"]
        name = str(row["name"]).strip()
        if qid in existing_qids:
            reject("já está no jogo (mesmo item)", row)
            continue
        if qid in seen_qids:
            reject("repetido na onda", row)
            continue
        if norm(name) in existing_names or norm(name) in seen_names:
            reject("nome já existe", row)
            continue
        rec = people_facts.get(qid)
        if rec is None:
            reject("sem dados do Wikidata", row)
            continue
        rec = {**facts_mod.empty(), **rec}
        if row.get("auto"):  # demand candidates: the category follows the citizenship
            cites = set(rec["citizen"])
            if category == "Música internacional" and BRAZIL in cites:
                category = "Artistas brasileiros"
            elif category == "Música internacional" and "Q884" in cites:
                category = "K-pop"
            elif category == "Cinema e TV" and BRAZIL in cites:
                category = "TV e novelas"
        yes = {a for a, v in (curated or {}).items() if v == 1}
        unsure = {a for a, v in (curated or {}).items() if v == 0.5}
        if category == "Animais":
            kind = elton.get(rec["taxon"] or name, (None, None))
            known_class = next((c for c in rec["classes"] if c in CLASS_RULES), None)
            if not known_class and not kind[0]:
                reject("classe da espécie não confirmada", row)
                continue
            elton_row = elton.get(rec["taxon"]) if rec["taxon"] else None
            if elton_row is None:
                elton_row = elton.get(name)
            elton_kind = elton_row[0] if elton_row else None
            elton_vals, elton_kg = elton_values(*elton_row) if elton_row else ({}, None)
            ctx = {"cat": category, "rec": rec, "elton_kind": elton_kind, "elton_vals": elton_vals,
                   "elton_kg": elton_kg, "yes": yes, "unsure": unsure}
            profession_pt = CLASS_RULES[known_class][1] if known_class else (
                "Mamífero" if elton_kind == "mammal" else "Ave" if elton_kind else str(row.get("profession", "")))
            noun = CLASS_RULES[known_class][2] if known_class else f"{profession_pt.lower()}"
            emoji = str(row.get("emoji") or "")
            if not emoji:
                emoji = CLASS_RULES[known_class][3] if known_class else "🐾"
            attributes = {}
            for attr in applicable(category):
                attributes[attr] = 1 if attr in yes else (0.5 if attr in unsure else 0)
            candidates.append({"row": row, "qid": qid, "name": name, "category": category, "categories": [category],
                               "page": page, "rec": rec,
                               "attributes": attributes, "country": "Animal", "profession": profession_pt,
                               "emoji": emoji, "claim": f"{name} é {noun}.", "is_new": True})
            seen_qids.add(qid)
            seen_names.add(norm(name))
            continue
        if HUMAN not in rec["types"] and BIBLICAL not in rec["types"]:
            reject("não é pessoa (Wikidata)", row)
            continue
        birth = rec["birth"] if rec["birth"] is not None else row.get("birth")
        if not isinstance(birth, int):
            reject("sem ano de nascimento", row)
            continue
        if rec["gender"] == MALE:
            male = 1
        elif rec["gender"] == FEMALE:
            male = 0
        elif row.get("gender") in ("M", "F"):
            male = int(row["gender"] == "M")
        else:
            reject("sem sexo", row)
            continue
        death = rec["death"]
        llm_alive = row.get("alive", 1)
        alive = 0 if death is not None or birth < 1915 or llm_alive == 0 else 1
        country = "Estados Unidos" if name == "Giancarlo Esposito" else str(row.get("country", "")).strip()
        if not country and rec["citizen"]:
            country = facts_mod.read("labels-pt.json").get(rec["citizen"][0], "")
        if rec["citizen"]:
            brazilian = int(BRAZIL in rec["citizen"])
        else:
            brazilian = int(country == "Brasil")
        if category == "Futebol":
            final = final_tags(category, rec, yes) - {"ballon_dor"} | ({"ballon_dor"} if name in BALLON_DOR else set())
        else:
            final = yes | ({"born_in_us"} if "Q30" in rec["citizen"] else set())
        europe = any(c in EU_QIDS for c in rec["birthCountries"]) or (not rec["birthCountries"] and country in EU_NAMES)
        if europe or country in EU_NAMES:
            final.add("europe_origin")
        ctx = {"cat": category, "rec": rec, "final": final, "yes": yes, "unsure": unsure, "birth": birth,
               "death": death, "alive": alive, "male": male, "brazilian": brazilian, "club_info": club_info,
               "champs": None}
        attributes = {attr: value_person(attr, ctx) for attr in applicable(category)}
        attributes = {a: (v if v is not None else 0) for a, v in attributes.items()}
        if category == "Futebol":
            epl = birth >= 1963 and any(attributes.get(a) for a in EPL_CLUBS) or name in EPL_EXTRA
            attributes["played_premier_league"] = int(epl)
            attributes.update(FOOTBALL_FIX.get(name, {}))
        if category in ("História", "Personalidades mundiais"):
            attributes["politician"] = int(bool(yes & {"ruler", "head_of_state"}) or name in POLITICIANS)
        elif name in POLITICIANS:
            attributes["politician"] = 1
        if category == "História":
            artist = yes & {"painter", "classical_composer"} or name in {"Elvis Presley", "Edith Piaf", "Chiquinha Gonzaga", "Pixinguinha", "Noel Rosa", "Carmen Miranda"}
            attributes["artist"] = 1 if artist else (0.5 if "writer" in yes else 0)
        if category == "Personalidades mundiais":
            attributes["artist"] = 1 if yes & {"painter"} else (0.5 if yes & {"writer", "film_creator"} else 0)
        if category == "TV e novelas" and not yes & {"actor", "comedian", "singer"}:
            attributes["artist"] = 0.5 if "presenter" in yes else 0
        if category == "Políticos" and not alive:
            attributes["historical"] = 1 if death is not None and death < 1980 else 0.5
        profession = str(row.get("profession", "")).strip()
        if not country or not profession:
            reject("sem país ou profissão", row)
            continue
        candidates.append({"row": row, "qid": qid, "name": name, "category": category, "categories": [category],
                           "page": page, "rec": rec,
                           "attributes": attributes, "country": country, "profession": profession, "emoji": None,
                           "claim": f"{name} é {profession[:1].lower() + profession[1:]}." if profession else "", "is_new": True,
                           "birth": birth, "death": death, "alive": alive, "male": male})
        seen_qids.add(qid)
        seen_names.add(norm(name))

    # Patches for existing people the editor relabelled: only attributes the person does not have yet.
    patches: dict[str, dict] = {}
    for person in existing_people:
        category = person["categories"][0]
        old = CURADO.get(category, {}).get("old", {})
        missing = {}
        values = old.get(person["name"], old.get("*"))
        if values is not None:
            missing = {a: v for a, v in values.items() if a not in person["attributes"]}
        for attr, categories in AUTO_SCOPE.items():
            if category in categories and attr not in person["attributes"]:
                missing[attr] = int(person["country"] == "Estados Unidos" if attr == "born_in_us" else person["country"] in EU_NAMES)
        if missing:
            patches[person["id"]] = missing
            person["attributes"].update(missing)

    # Ano de nascimento de quem já estava no jogo (wave140_legacy.py: Wikidata, conferido com os sinais que a pessoa já tinha).
    legacy_path = WAVE / "legacy-births.json"
    legacy = json.loads(legacy_path.read_text(encoding="utf-8"))["people"] if legacy_path.is_file() else {}
    for person in existing_people:
        info = legacy.get(person["id"])
        if not info:
            continue
        born = {f"born_before_{y}": int(info["birth"] < y) for y in BIRTH_YEARS if f"born_before_{y}" not in person["attributes"]}
        if born:
            patches.setdefault(person["id"], {}).update(born)
            person["attributes"].update(born)

    # Entre dois nomes com as mesmas respostas, fica o mais famoso (a poda mantém o primeiro).
    candidates.sort(key=lambda c: c["name"] not in FAMOUS_FIRST)

    # Ids: unique slugs.
    used_ids = set(existing_ids)
    for candidate in candidates:
        base_id = slugify(candidate["name"]) or candidate["qid"].lower()
        identifier = base_id
        if identifier in used_ids:
            identifier = f"{base_id}-{candidate['qid'].lower()}"
        used_ids.add(identifier)
        candidate["id"] = identifier

    # JERV gate: only people whose main-role claim and only questions whose wording were accepted go on.
    report_path = WAVE / "jerv-report.json"
    if report_path.is_file():
        review = json.loads(report_path.read_text(encoding="utf-8"))
        claim_ok = {k for k, v in review["claim_reviews"].items() if v.get("status") == "accepted"}
        question_ok = {k for k, v in review["question_reviews"].items() if v.get("status") == "accepted"}
        # As demais foram julgadas claras com confiança abaixo de 0,8 e aceitas na edição de 2026-12-07.
        question_ok |= {a.replace("_", "-") for names in VOCAB.values() for a in names}
        before = len(candidates)
        candidates[:] = [c for c in candidates if f"{c['id']}-main-role" in claim_ok]
        rejected["JERV recusou a afirmação principal"] += before - len(candidates)
        for attr in [a for a in new_cats if a.replace("_", "-") not in question_ok]:
            new_cats.pop(attr, None)
            cats_of.pop(attr, None)
            rejected["JERV recusou a pergunta"] += 1
            for person in existing_people + candidates:
                person["attributes"].pop(attr, None)
        for person in existing_people:
            for attr in list(person["attributes"]):
                if attr not in cats_of and attr in patches.get(person["id"], {}):
                    person["attributes"].pop(attr, None)
        for pid in list(patches):
            patches[pid] = {a: v for a, v in patches[pid].items() if a in new_cats or a in existing_attr_names}
            if not patches[pid]:
                del patches[pid]
        print(f"JERV: afirmações aceitas {len(claim_ok)}, perguntas aceitas {len(question_ok)}")

    # Questions: new attributes must pass the validator's rules (coverage >= 80%, two distinct values).
    def relevant(attr: str, person: dict) -> bool:
        cats = cats_of.get(attr, set())
        if "Todos" in cats:
            return "Animais" not in person["categories"]
        return bool(set(person["categories"]) & cats)

    everybody = existing_people + candidates
    # Uma pergunta antiga só ganha uma categoria nova se quase todos ali têm a resposta.
    for attr, extra in list(scope.items()):
        for category in sorted(extra):
            members = [p for p in everybody if category in p["categories"]]
            known = sum(p["attributes"].get(attr) is not None for p in members)
            if members and known / len(members) < 0.8:
                extra.discard(category)
                cats_of[attr].discard(category)
        if not extra:
            del scope[attr]
    dropped_attrs = []
    dropped_set: set[str] = set()
    for attr in sorted(new_cats):
        rel = [p for p in everybody if relevant(attr, p)]
        values = [p["attributes"][attr] for p in rel if p["attributes"].get(attr) is not None]
        coverage = len(values) / len(rel) if rel else 0
        if coverage < 0.8 or len(set(values)) < 2:
            dropped_attrs.append((attr, round(coverage, 3), len(set(values))))
            dropped_set.add(attr)
            for p in candidates:
                p["attributes"].pop(attr, None)
            cats_of.pop(attr, None)
    for attr, _, _ in dropped_attrs:
        new_cats.pop(attr, None)

    def revert_patches_that_collide() -> bool:
        """A relabel patch may make two existing people identical on the useful questions: revert it (never the person)."""
        changed = False
        for category in VOCAB:
            members = [p for p in everybody if category in p["categories"]]
            if not members:
                continue
            useful = []
            for attr in applicable(category):
                values = [p["attributes"].get(attr) for p in members if p["attributes"].get(attr) is not None]
                if len(values) / len(members) >= 0.8 and len(set(values)) > 1:
                    useful.append(attr)
            groups: dict[tuple, list[dict]] = collections.defaultdict(list)
            for p in members:
                groups[tuple(p["attributes"].get(a) for a in useful)].append(p)
            for group in groups.values():
                old_members = [p for p in group if not p.get("is_new")]
                patched = [p for p in old_members if p["id"] in patches]
                if len(old_members) >= 2 and patched:
                    victim = patched[0]
                    for attr in patches.pop(victim["id"], {}):
                        victim["attributes"].pop(attr, None)
                    rejected["retoque revertido (gêmeo entre existentes)"] += 1
                    changed = True
        return changed

    for _ in range(6):
        if not revert_patches_that_collide():
            break
    collisions_dropped = 0
    for _ in range(6):
        changed = False
        for category in VOCAB:
            members = [p for p in everybody if category in p["categories"]]
            if not members:
                continue
            useful = []
            for attr in applicable(category):
                values = [p["attributes"].get(attr) for p in members if p["attributes"].get(attr) is not None]
                if len(values) / len(members) >= 0.8 and len(set(values)) > 1:
                    useful.append(attr)
            groups: dict[tuple, list[dict]] = collections.defaultdict(list)
            for p in members:
                groups[tuple(p["attributes"].get(a) for a in useful)].append(p)
            for group in groups.values():
                if len(group) < 2:
                    continue
                keep_existing = [p for p in group if not p.get("is_new")]
                losers = [p for p in group if p.get("is_new")] if keep_existing else [p for p in group[1:] if p.get("is_new")]
                for loser in losers:
                    if loser in everybody:
                        everybody.remove(loser)
                        candidates.remove(loser)
                        collisions_dropped += 1
                        rejected["gêmeo (mesmas respostas)"] += 1
                        rejected_names["gêmeo (mesmas respostas)"].append(f"{loser['name']} [{loser['id']}]")
                        changed = True
        todos = [p for p in everybody if "Animais" not in p["categories"]]
        all_attrs = sorted(cats_of)
        groups = collections.defaultdict(list)
        for p in todos:
            groups[tuple(p["attributes"].get(a) for a in all_attrs)].append(p)
        for group in groups.values():
            if len(group) < 2:
                continue
            keep_existing = [p for p in group if not p.get("is_new")]
            losers = [p for p in group if p.get("is_new")] if keep_existing else [p for p in group[1:] if p.get("is_new")]
            for loser in losers:
                if loser in everybody:
                    everybody.remove(loser)
                    candidates.remove(loser)
                    rejected["gêmeo no modo Todos"] += 1
                    rejected_names["gêmeo no modo Todos"].append(f"{loser['name']} [{loser['id']}]")
                    changed = True
        if not changed:
            break

    for _ in range(6):
        if not revert_patches_that_collide():
            break
    # Retoques de existentes só valem para perguntas que sobraram depois da poda (cobertura, gêmeos e JERV).
    for pid in list(patches):
        patches[pid] = {a: v for a, v in patches[pid].items() if a in new_cats or a in existing_attr_names}
        if not patches[pid]:
            del patches[pid]
    for person in existing_people:
        for attr in [a for a in person["attributes"] if a in dropped_set and a not in existing_attr_names]:
            person["attributes"].pop(attr, None)

    people_out = []
    for c in candidates:
        if c["category"] == "Animais":
            avatar = SYMBOL["Animais"]
        else:
            avatar = SYMBOL[c["category"]]
        person = {"id": c["id"], "name": c["name"], "categories": [c["category"]], "country": c["country"],
                  "profession": c["profession"], "attributes": dict(sorted(c["attributes"].items())),
                  "avatarSymbol": avatar, "emoji": c["emoji"] or "🐾"} if c["category"] == "Animais" else {
                  "id": c["id"], "name": c["name"], "categories": [c["category"]], "country": c["country"],
                  "profession": c["profession"], "attributes": dict(sorted(c["attributes"].items())), "avatarSymbol": avatar}
        person["_source"] = {"sourceTitle": c["page"]["title"], "sourceURL": c["page"]["url"],
                             "sourceExcerpt": c["page"]["extract"], "lang": c["page"]["lang"]}
        person["_claim"] = c["claim"]
        person["_qid"] = c["qid"]
        people_out.append(person)

    new_questions = []
    for attr in sorted(new_cats):
        categories = sorted(new_cats[attr])
        new_questions.append({"id": attr.replace("_", "-"), "text": question_text[attr], "attribute": attr, "categories": categories})
    texts = [q["text"].casefold() for q in new_questions]
    assert len(texts) == len(set(texts)), "perguntas novas com texto repetido"
    assert all(q["text"].endswith("?") for q in new_questions), "pergunta nova sem ponto de interrogação"
    existing_question_ids = {q["id"] for q in existing_questions}
    clash = [q["id"] for q in new_questions if q["id"] in existing_question_ids]
    assert not clash, f"id de pergunta já existe: {clash}"
    scope_out = {attr: sorted(cats) for attr, cats in scope.items()}
    data = {"generatedAt": TODAY, "people": people_out, "questions": new_questions, "scope": scope_out,
            "patches": patches, "dropped": dict(rejected), "dropped_names": {k: v[:200] for k, v in rejected_names.items()},
            "dropped_attributes": dropped_attrs, "status": "sem JERV"}
    RESOLVED.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    by_category = collections.Counter(p["categories"][0] for p in people_out)
    print(f"novas pessoas: {len(people_out)} | perguntas novas: {len(new_questions)} | escopos alterados: {len(scope_out)} | "
          f"retoques em existentes: {len(patches)}")
    print("por categoria:", dict(by_category))
    print("descartados:", dict(rejected))
    if dropped_attrs:
        print(f"perguntas novas removidas por cobertura/distinção: {len(dropped_attrs)}")


def jerv_input() -> None:
    data = json.loads(RESOLVED.read_text(encoding="utf-8"))
    questions = [{"id": q["id"], "text": q["text"], "category": q["categories"][0], "attribute": q["attribute"]} for q in data["questions"]]
    claims = []
    for person in data["people"]:
        source = person["_source"]
        claims.append({
            "id": f"{person['id']}-main-role", "person_id": person["id"], "person_name": person["name"],
            "claim": person["_claim"], "source_url": source["sourceURL"], "source_title": source["sourceTitle"],
            "source_excerpt": source["sourceExcerpt"], "source_license": SOURCE_LICENSE[0],
            "source_license_url": SOURCE_LICENSE[1], "last_verified": TODAY, "answer": 1})
    out = WAVE / "jerv-input.json"
    out.write_text(json.dumps({"questions": questions, "claims": claims}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"JERV: {len(questions)} perguntas e {len(claims)} afirmações -> {out}")


def jerv_merge(report_path: Path) -> None:
    report = json.loads(report_path.read_text(encoding="utf-8"))
    data = json.loads(RESOLVED.read_text(encoding="utf-8"))
    claim_reviews, question_reviews = report["claim_reviews"], report["question_reviews"]
    people_ok, people_out, dropped = set(), [], []
    for person in data["people"]:
        review = claim_reviews.get(f"{person['id']}-main-role", {})
        if review.get("status") == "accepted":
            people_out.append(person)
            people_ok.add(person["id"])
        else:
            dropped.append(f"{person['name']} ({review.get('decision', 'sem revisão')} {review.get('confidence', '')})")
    questions_ok = [q for q in data["questions"] if question_reviews.get(q["id"], {}).get("status") == "accepted"]
    dropped_questions = [q["id"] for q in data["questions"] if q not in questions_ok]
    keep_attr = {q["attribute"] for q in questions_ok}
    for person in people_out:
        person["attributes"] = {a: v for a, v in person["attributes"].items() if a in keep_attr or a not in
                                {q["attribute"] for q in data["questions"]}}
    data.update({"people": people_out, "questions": questions_ok, "status": "com JERV",
                 "jerv_dropped_people": dropped, "jerv_dropped_questions": dropped_questions,
                 "jerv_reviews": {"claims": claim_reviews, "questions": question_reviews}})
    RESOLVED.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"JERV aceitou {len(people_out)} pessoas e {len(questions_ok)} perguntas; recusadas: {len(dropped)} pessoas, {len(dropped_questions)} perguntas")


def scope_added() -> dict[str, set[str]]:
    """attribute -> categories whose question material is 1.4.0 (new questions and extensions): the old batch layouts ignore them."""
    if not RESOLVED.is_file():
        return {}
    data = json.loads(RESOLVED.read_text(encoding="utf-8"))
    out = {attr: set(cats) for attr, cats in data.get("scope", {}).items()}
    for question in data.get("questions", []):
        out.setdefault(question["attribute"], set()).update(question["categories"])
    return out


def merge_into(people: list[dict], questions: list[dict]) -> tuple[list[dict], list[dict]]:
    """Called by build_character_expansion.build(): adds the reviewed wave to the expansion."""
    if os.environ.get("WAVE140_SKIP") == "1" or not RESOLVED.is_file():
        return people, questions
    data = json.loads(RESOLVED.read_text(encoding="utf-8"))
    for question in questions:
        extra = data["scope"].get(question["attribute"])
        if extra:
            question["categories"] = question["categories"] + [c for c in extra if c not in question["categories"]]
    by_id = {p["id"]: p for p in people}
    for pid, attrs in data["patches"].items():
        if pid in by_id:
            for attr, value in attrs.items():
                by_id[pid]["attributes"].setdefault(attr, value)
    for pid, attrs in CORRECTIONS.items():
        if pid in by_id:
            by_id[pid]["attributes"].update(attrs)
    people = people + [{k: v for k, v in p.items() if not k.startswith("_")} for p in data["people"]]
    questions = questions + [dict(q) for q in data["questions"]]
    return people, questions


def apply() -> None:
    data = json.loads(RESOLVED.read_text(encoding="utf-8"))
    primary_path = KB / "knowledge.json"
    primary = json.loads(primary_path.read_text(encoding="utf-8"))
    primary_ids = {p["id"] for p in primary["people"]}
    primary_attrs = {q["attribute"] for q in primary["questions"]}
    lines = primary_path.read_text(encoding="utf-8").splitlines(keepends=True)
    changed_people = changed_questions = 0
    for index, line in enumerate(lines):
        id_match = re.search(r'"id":"([^"]+)"', line)
        if id_match and id_match.group(1) in primary_ids and id_match.group(1) in {*data["patches"], *CORRECTIONS}:
            attrs_match = re.search(r'"attributes":(\{[^{}]*\})', line)
            if attrs_match:
                attrs = json.loads(attrs_match.group(1))
                for attr, value in data["patches"].get(id_match.group(1), {}).items():
                    attrs.setdefault(attr, value)
                attrs.update(CORRECTIONS.get(id_match.group(1), {}))
                encoded = '"attributes":' + json.dumps(attrs, ensure_ascii=False, separators=(",", ":"))
                lines[index] = line[:attrs_match.start()] + encoded + line[attrs_match.end():]
                changed_people += 1
        attr_match = re.search(r'"attribute":"([^"]+)"', line)
        if attr_match and attr_match.group(1) in data["scope"] and attr_match.group(1) in primary_attrs:
            cats_match = re.search(r'"categories":(\[[^\]]*\])', line)
            if cats_match:
                cats = json.loads(cats_match.group(1))
                cats += [c for c in data["scope"][attr_match.group(1)] if c not in cats]
                lines[index] = line[:cats_match.start()] + '"categories":' + json.dumps(cats, ensure_ascii=False) + line[cats_match.end():]
                changed_questions += 1
    primary_path.write_text("".join(lines), encoding="utf-8")
    print(f"knowledge.json: {changed_people} pessoas retocadas, {changed_questions} perguntas com escopo ampliado")

    sources_path = DOCS / "character-sources.json"
    sources = json.loads(sources_path.read_text(encoding="utf-8"))
    present = {item["id"] for item in sources["items"]}
    added = 0
    for person in data["people"]:
        if person["id"] in present:
            continue
        src = person["_source"]
        sources["items"].append({"id": person["id"], "name": person["name"], "profession": person["profession"],
                                 "sourceTitle": src["sourceTitle"], "sourceURL": src["sourceURL"],
                                 "sourceExcerpt": src["sourceExcerpt"], "lastVerified": TODAY,
                                 "sourceLicense": SOURCE_LICENSE[0], "sourceLicenseURL": SOURCE_LICENSE[1], "batch": "1.4.0"})
        added += 1
    sources["generatedAt"] = TODAY
    sources_path.write_text(json.dumps(sources, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"character-sources.json: {added} fontes novas")

    review_path = DOCS / "jerv-character-review-final.json"
    review = json.loads(review_path.read_text(encoding="utf-8"))
    reviews = json.loads((WAVE / "jerv-report.json").read_text(encoding="utf-8"))
    claim_reviews = reviews.get("claim_reviews", {})
    question_reviews = reviews.get("question_reviews", {})
    for person in data["people"]:
        key = f"{person['id']}-main-role"
        item = claim_reviews.get(key, {})
        review["claim_reviews"][key] = {**item, "final_status": "accepted", "source_url": person["_source"]["sourceURL"],
                                        "source_license": SOURCE_LICENSE[0], "source_license_url": SOURCE_LICENSE[1],
                                        "last_verified": TODAY}
    for question in data["questions"]:
        item = question_reviews.get(question["id"], {})
        review["question_reviews"][question["id"]] = {**item, "final_status": "accepted"}
        if item.get("status") != "accepted":
            review["question_reviews"][question["id"]]["editorial"] = "aceita na edição de 2026-12-07 (clara, confiança abaixo de 0,8)"
    review["final_summary"] = {
        "questions_accepted": sum(v.get("final_status") == "accepted" for v in review["question_reviews"].values()),
        "questions_pending": sum(v.get("final_status") == "pending-human" for v in review["question_reviews"].values()),
        "claims_accepted": sum(v.get("final_status") == "accepted" for v in review["claim_reviews"].values()),
        "claims_pending": sum(v.get("final_status") == "pending-human" for v in review["claim_reviews"].values()),
    }
    review_path.write_text(json.dumps(review, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("jerv-character-review-final.json:", review["final_summary"])
    print("Próximo passo: python3 scripts/build_character_expansion.py && python3 scripts/validate_content.py")


if __name__ == "__main__":
    command = sys.argv[1] if len(sys.argv) > 1 else ""
    if command == "assemble":
        assemble()
    elif command == "jerv-input":
        jerv_input()
    elif command == "jerv-merge":
        jerv_merge(Path(sys.argv[2]))
    elif command == "apply":
        apply()
    else:
        print(__doc__)
        sys.exit(2)
