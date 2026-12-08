#!/usr/bin/env python3
"""Curadoria da 1.4.1: correções de dados dos animais, nomes e retirada de pessoas e perguntas.

Aplica, de forma idempotente, as mudanças que a auditoria da 1.4.0 pediu:
- fatos de animais que estavam errados (insetos em mamíferos marinhos e albatroz; status IUCN ausente
  ou zerado para espécies ameaçadas; classe réptil ausente para a cobra-de-duas-cabeças);
- nomes científicos trocados por nome comum em português, quando o nome comum é conhecido;
- pessoas (animais) retiradas por não terem nome comum confiável;
- perguntas retiradas (listas REMOVE_QUESTIONS).

Mantém em sincronia os arquivos que o validate_content.py cruza: fontes (um item por pessoa, com o
mesmo nome) e o relatório JERV final (uma revisão por pergunta e uma por pessoa).

Uso: python3 scripts/curadoria_1_4_1.py [--check]
  --check  só valida que a aplicação seria idempotente (não grava).
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
EXPANSION = ROOT / "iosApp/Resources/KnowledgeBase/character-expansion.json"
SOURCES = ROOT / "docs/content/character-sources.json"
JERV_FINAL = ROOT / "docs/content/jerv-character-review-final.json"
PRIMARY = ROOT / "iosApp/Resources/KnowledgeBase/knowledge.json"

# Fatos de animais: nome -> {atributo: valor}. Valores conferidos contra o status IUCN e a biologia da espécie.
FACT_FIXES: dict[str, dict[str, int]] = {
    # Mamíferos marinhos e albatroz não comem insetos.
    "Morsa": {"animal_insetos": 0},
    "Baleia-azul": {"animal_insetos": 0},
    "Lontra-marinha": {"animal_insetos": 0},
    "Balaenoptera edeni": {"animal_insetos": 0},
    "Arctocephalus philippii": {"animal_insetos": 0},
    "Albatroz-errante": {"animal_insetos": 0},
    # Espécies ameaçadas (IUCN: vulnerável, em perigo ou criticamente em perigo) estavam como 0 ou ausentes.
    "Rinoceronte-de-sumatra": {"animal_ameacado": 1},
    "Lémur-de-cauda-anelada": {"animal_ameacado": 1},
    "Gato-de-cabeça-chata": {"animal_ameacado": 1},
    "Sagui-leãozinho": {"animal_ameacado": 1},
    "Coelho-de-amami": {"animal_ameacado": 1},
    "Dendrolagus goodfellowi": {"animal_ameacado": 1},
    "Gymnobelideus leadbeateri": {"animal_ameacado": 1},
    "Oreophasis derbianus": {"animal_ameacado": 1},
    # Amphisbaena é um lagarto sem patas: réptil.
    "Cobra-de-duas-cabeças": {"animal_classe_reptil": 1},
}

# Nome científico -> nome comum usado em português.
RENAMES: dict[str, str] = {
    "Mellisuga helenae": "Beija-flor-abelha",
    "Buceros bicornis": "Calau-bicornio",
    "Macaca fascicularis": "Macaco-caranguejeiro",
    "Apodemus agrarius": "Rato-do-campo",
    "Apteryx australis": "Kiwi-castanho",
    "Alcedo meninting": "Martim-pescador-de-orelha-azul",
    "Rousettus aegyptiacus": "Morcego-egípcio",
    "Dendrolagus goodfellowi": "Canguru-arborícola-de-Goodfellow",
    "Arctocephalus philippii": "Lobo-marinho-de-Juan-Fernández",
    "Lagostrophus fasciatus": "Wallaby-de-faixas",
    "Gymnobelideus leadbeateri": "Possum-de-Leadbeater",
    "Anathana ellioti": "Tupaia-de-Madras",
    "Oreophasis derbianus": "Mutum-chifrudo",
    "Lophocebus albigena": "Mangabei-cinzento",
    "Salanoia concolor": "Mangusto-marrom",
    "Miopithecus talapoin": "Macaco-talapoin",
    "Corvus nasicus": "Corvo-cubano",
    "Setifer setosus": "Tenrec-ouriço",
    "Makalata didelphoides": "Rato-espinhoso",
    "Balaenoptera edeni": "Baleia-de-Bryde",
}

# Animais com nome científico sem nome comum confiável: saem do jogo.
REMOVE_PEOPLE: list[str] = [
    "Sapayoa aenigma",
    "Arachnothera magna",
    "Octodontomys gliroides",
    "Didelphis imperfecta",
    "Funambulus sublineatus",
    "Megaerops wetmorei",
    "Sigmodon ochrognathus",
    "Delanymys brooksi",
    "Macrotus waterhousii",
]

# Correções de fatos fora dos animais: cada uma foi conferida contra a definição da pergunta.
FACT_FIXES.update({
    # Courtois, Salah e Lucy Bronze não venceram o prêmio de melhor jogador do mundo (Courtois ganhou o de goleiro).
    "Thibaut Courtois": {"fifa_best": 0},
    "Mohamed Salah": {"fifa_best": 0},
    "Lucy Bronze": {"fifa_best": 0},
    # Gêneros errados na amostra da lista não revisada.
    "Rita Lee": {"genre_bossa": 0},
    "Sérgio Mendes": {"genre_rock": 0},
})

# Texto reescrito (mesmos dados). Registrado no relatório JERV como reescrita, sem nova revisão.
QUESTION_TEXT_FIXES: dict[str, str] = {
    "brazil-history": "Teve papel na história do Brasil?",
}
QUESTION_TEXT_NOTE = (
    "Reescrita na 1.4.1: 'Faz parte da história do Brasil?' virou 'Teve papel na história do Brasil?', "
    "com os mesmos dados. Sem nova revisão do JERV."
)

# Pessoas do conteúdo principal (knowledge.json, uma pessoa por linha): troca pontual na linha da pessoa.
# Alisson não venceu o prêmio de melhor jogador (ganhou o de goleiro); Ivete Sangalo não é do jazz.
PRIMARY_FACT_FIXES: dict[str, dict[str, int]] = {
    "alisson-becker": {"fifa_best": 0},
    "ivete-sangalo": {"genre_jazz": 0},
}


def strip_primary(text: str) -> tuple[str, int]:
    """Tira os atributos retirados do conteúdo principal (uma pessoa por linha, JSON compacto)."""
    import re

    removed = 0
    for attribute in REMOVE_ATTRIBUTES:
        value = r'[0-9]+(?:\.[0-9]+)?'
        text, n1 = re.subn(rf'"{attribute}":{value},', '', text)
        text, n2 = re.subn(rf',"{attribute}":{value}\}}', '}', text)
        removed += n1 + n2
    return text, removed


def patch_primary(text: str) -> tuple[str, int]:
    """Troca o valor de um atributo dentro da linha de uma pessoa do conteúdo principal."""
    import re

    changed = 0
    lines = text.split("\n")
    for person_id, changes in PRIMARY_FACT_FIXES.items():
        matches = [i for i, line in enumerate(lines) if line.startswith(f'    {{"id":"{person_id}",')]
        if len(matches) != 1:
            raise SystemExit(f"pessoa principal deve existir uma vez: {person_id!r} ({len(matches)} encontradas)")
        index = matches[0]
        for attribute, value in changes.items():
            pattern = re.compile(rf'"{attribute}":([01])')
            found = pattern.findall(lines[index])
            if len(found) != 1:
                raise SystemExit(f"atributo {attribute!r} deve aparecer uma vez em {person_id!r}")
            if found[0] != str(value):
                lines[index] = pattern.sub(f'"{attribute}":{value}', lines[index], count=1)
                changed += 1
    return "\n".join(lines), changed

# Perguntas retiradas, por atributo (estável entre as versões). Motivos:
# - animal_dinossauro: nenhum animal responde sim.
# - animal_folhas: repete animal_vegetais (folhas ⊂ plantas); animal_carnica: 4 sins, pergunta de nicho.
# - ai_business e classic_cinema: JERV com confiança < 0,35, texto vago.
# - brazil_history: JERV marcou ambígua. Não sai: sem ela, Henrique VIII/D. João VI e Maria I/Elizabeth I
#   ficariam indistinguíveis. O texto passa a "Teve papel na história do Brasil?", com os mesmos dados.
# - founded_outside_us: JERV com confiança 0,39 (fundador x empresa).
# - luxury_goods_leader fica: sem ela Arnault e Slim ficam indistinguíveis; o texto é claro.
# - genre_mpb: rótulo amplo demais, com erros na amostra; retirá-lo custa quase nada no simulador.
#   genre_pop fica: é o que separa Edu Lobo de Marcos Valle (o validador exige pessoas distinguíveis).
#   Milton Nascimento segue com genre_rock=1 do HEAD: o valor é duvidoso, mas trocá-lo deixaria Milton
#   idêntico a Paulinho da Viola. Pendência: um atributo de samba resolveria.
REMOVE_ATTRIBUTES: list[str] = [
    "animal_dinossauro", "animal_folhas", "animal_carnica",
    "ai_business", "classic_cinema", "founded_outside_us",
    "genre_mpb",
]


def load(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def dump(path: Path, data) -> None:
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def apply(expansion: dict, sources: dict, review: dict) -> dict:
    stats = {"facts": 0, "renamed": 0, "people_removed": 0, "questions_removed": 0}
    people = expansion["people"]
    by_name: dict[str, list[dict]] = {}
    for person in people:
        by_name.setdefault(person["name"], []).append(person)

    def one(name: str) -> dict:
        matches = by_name.get(name, [])
        if len(matches) != 1:
            raise SystemExit(f"nome deve existir uma vez: {name!r} ({len(matches)} encontrados)")
        return matches[0]

    renamed_ids: dict[str, str] = {}
    for old, new in RENAMES.items():
        if not by_name.get(old) and by_name.get(new):  # já aplicada
            continue
        person = one(old)
        renamed_ids[person["id"]] = new
        if person["name"] != new:
            person["name"] = new
            stats["renamed"] += 1
    by_name = {}
    for person in people:
        by_name.setdefault(person["name"], []).append(person)

    for name, changes in FACT_FIXES.items():
        person = one(RENAMES.get(name, name) if not by_name.get(name) else name)
        for attribute, value in changes.items():
            if person["attributes"].get(attribute) != value:
                person["attributes"][attribute] = value
                stats["facts"] += 1

    remove_ids = set()
    for name in REMOVE_PEOPLE:
        if by_name.get(name):  # ainda não removida
            remove_ids.add(one(name)["id"])
    if remove_ids:
        before = len(people)
        expansion["people"] = [p for p in people if p["id"] not in remove_ids]
        stats["people_removed"] = before - len(expansion["people"])

    remove_question_ids: set[str] = set()
    for attribute in REMOVE_ATTRIBUTES:
        found = [q for q in expansion["questions"] if q["attribute"] == attribute]
        if len(found) > 1:
            raise SystemExit(f"atributo de pergunta ambíguo: {attribute!r}")
        if found:
            remove_question_ids.add(found[0]["id"])
    if remove_question_ids:
        before = len(expansion["questions"])
        expansion["questions"] = [q for q in expansion["questions"] if q["id"] not in remove_question_ids]
        stats["questions_removed"] = before - len(expansion["questions"])
    remove_questions = remove_question_ids
    stats["texts"] = 0
    for question in expansion["questions"]:
        new_text = QUESTION_TEXT_FIXES.get(question["id"])
        if new_text and question["text"] != new_text:
            question["text"] = new_text
            stats["texts"] += 1
    # O validador exige que nenhum atributo de pessoa fique sem pergunta: tira o atributo de cada registro.
    stats["attributes_stripped"] = 0
    for person in expansion["people"]:
        for attribute in REMOVE_ATTRIBUTES:
            if person["attributes"].pop(attribute, None) is not None:
                stats["attributes_stripped"] += 1

    # Fontes: um item por pessoa, com o mesmo nome.
    sources["items"] = [item for item in sources["items"] if item["id"] not in remove_ids]
    for item in sources["items"]:
        if item["id"] in renamed_ids:
            item["name"] = renamed_ids[item["id"]]

    # Relatório JERV: uma revisão por pergunta e uma por pessoa (afirmação principal).
    qr = review.get("question_reviews", {})
    for question_id in remove_questions:
        qr.pop(question_id, None)
    for question_id in QUESTION_TEXT_FIXES:
        if question_id in qr:
            qr[question_id]["decision"] = "rewritten-1.4.1"
            qr[question_id]["note"] = QUESTION_TEXT_NOTE
    cr = review.get("claim_reviews", {})
    for person_id in remove_ids:
        cr.pop(f"{person_id}-main-role", None)
    return stats


def main() -> None:
    check = "--check" in sys.argv
    expansion = load(EXPANSION)
    sources = load(SOURCES)
    review = load(JERV_FINAL)
    stats = apply(expansion, sources, review)
    primary_text = PRIMARY.read_text(encoding="utf-8")
    primary_text, primary_changes = patch_primary(primary_text)
    primary_text, stripped_primary = strip_primary(primary_text)
    stats["primary_facts"] = primary_changes
    stats["primary_attributes_stripped"] = stripped_primary
    print("alterações:", stats)
    if check:
        again = json.loads(json.dumps(expansion))
        again_sources = json.loads(json.dumps(sources))
        again_review = json.loads(json.dumps(review))
        second = apply(again, again_sources, again_review)
        second["primary_facts"] = patch_primary(primary_text)[1]
        second["primary_attributes_stripped"] = strip_primary(primary_text)[1]
        print("segunda aplicação (deve ser zero):", second)
        return
    dump(EXPANSION, expansion)
    dump(SOURCES, sources)
    dump(JERV_FINAL, review)
    if primary_changes or stripped_primary:
        PRIMARY.write_text(primary_text, encoding="utf-8")
    print("gravado")


if __name__ == "__main__":
    main()
