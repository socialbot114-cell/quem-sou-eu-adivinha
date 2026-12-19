#!/usr/bin/env python3
"""Vocabulário da onda 1.4.0: as etiquetas de sim/não que cada categoria usa.

Os nomes que já existem no jogo reaproveitam a pergunta existente (mesmo texto). Os novos recebem o texto de NEW.
Escreve docs/content/waves/v140/vocab.json, lido pelos agentes (scripts/wave140.py) e pelo integrador.
"""
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).parents[1]
KB = ROOT / "iosApp/Resources/KnowledgeBase"
OUT = ROOT / "docs/content/waves/v140/vocab.json"

ANIMAL_BASE = [
    "animal_mamifero", "animal_insetos", "animal_outros_vertebrados", "animal_peixes", "animal_carnica",
    "animal_vegetais", "animal_frutas", "animal_sementes", "animal_folhas", "animal_nectar",
    "animal_menos_30g", "animal_menos_300g", "animal_menos_3kg", "animal_menos_30kg", "animal_menos_100kg",
    "animal_noturno", "animal_ameacado",
]

CATS = {
    "Futebol": ["football_coach", "football_pundit", "champions_winner", "libertadores_winner", "world_cup_winner",
                "ballon_dor", "fifa_best", "goalkeeper", "defender", "midfielder", "forward", "presenter", "singer",
                "actor", "reality_tv", "fashion_model", "businessperson", "comedian"],
    "Artistas brasileiros": ["singer", "actor", "presenter", "instrumentalist", "director", "composer", "writer",
                             "grammy_winner", "comedian", "band_member", "talent_judge", "child_star", "religious_figure",
                             "reality_tv", "fashion_model", "journalist", "samba_artist", "sertanejo_artist", "genre_mpb",
                             "genre_rock", "genre_pop", "genre_funk", "genre_bossa", "genre_pagode", "genre_axe", "genre_rap",
                             "genre_choro", "genre_jazz", "genre_electronic", "genre_forro", "genre_gospel", "genre_brega",
                             "born_in_bahia", "born_in_minas_gerais", "born_in_rio", "born_in_sao_paulo", "born_in_northeast",
                             "born_in_south"],
    "TV e novelas": ["actor", "presenter", "singer", "director", "comedian", "journalist", "news_anchor", "sports_tv",
                     "reality_tv", "religious_figure", "band_member", "soap_opera", "soap_lead", "soap_villain", "tv_globo",
                     "tv_sbt", "tv_record", "tv_band", "kids_tv", "auditorium_show", "cooking_tv", "malhacao", "brazil_film",
                     "child_star", "bbb_participant", "talent_judge", "comedy_show", "sitcom"],
    "Cinema e TV": ["actor", "cinema_director", "singer", "comedian", "presenter", "band_member", "athlete", "fashion_model",
                    "reality_tv", "oscar_winner", "superhero_film", "tv_series_lead", "science_fiction_franchise",
                    "action_franchise", "marvel", "dc_comics", "horror_film", "harry_potter", "star_wars", "romance_film",
                    "child_star", "sitcom", "fantasy_series", "netflix_star", "disney_star", "bond_film", "martial_arts",
                    "classic_cinema", "latin_tv", "brazil_film"],
    "Música internacional": ["singer", "band_member", "actor", "acted_in_film", "pop_music", "hip_hop", "latin_music",
                             "r_and_b", "country_music", "rock_music", "metal_music", "electronic_music", "classical_music",
                             "jazz_soul", "reggae_music", "lead_singer", "plays_guitar", "plays_piano", "plays_drums",
                             "grammy_international", "talent_show", "girl_group_member", "boy_band_member", "disney_star",
                             "child_star"],
    "K-pop": ["singer", "band_member", "actor", "kdrama_actor", "bts_member", "blackpink_member", "solo_artist", "rapper",
              "known_for_dance", "stray_kids_member", "twice_member", "exo_member", "shinee_member", "gidle_member",
              "aespa_member", "ive_member", "bigbang_member", "ioi_member", "red_velvet_member", "nct_member",
              "seventeen_member", "txt_member", "enhypen_member", "itzy_member", "le_sserafim_member", "newjeans_member",
              "got7_member", "mamamoo_member", "girls_generation_member", "super_junior_member", "ateez_member",
              "babymonster_member", "group_leader", "kpop_maknae", "main_vocalist"],
    "Outros esportes": ["basketball", "tennis", "motorsport", "team_sport", "olympic_medalist", "nba_champion",
                        "american_football", "golf", "combat_sports", "taller_than_two_meters", "volleyball",
                        "beach_volleyball", "swimming", "gymnastics", "athletics", "surf", "skate", "mma", "boxing", "judo",
                        "formula_one", "futsal", "winter_sports", "wwe", "esports", "paralympic", "grand_slam", "olympic_gold",
                        "world_champion", "sports_coach", "presenter", "singer", "actor", "reality_tv", "businessperson"],
    "Políticos": ["brazil_president", "us_president", "elected_office", "lawyer", "military_background",
                  "academic_background", "environmentalist", "physician", "independence_leader", "head_of_state",
                  "nobel_winner", "economist", "brazil_governor", "brazil_senator", "brazil_deputy", "brazil_mayor",
                  "brazil_minister", "stf_judge", "party_pt", "party_pl", "party_psdb", "party_mdb", "ran_president",
                  "bolsonaro_family", "prime_minister", "royalty", "impeached", "fame_before_politics", "scientist",
                  "writer", "activist"],
    "História": ["ruler", "inventor", "writer", "activist", "nobel_winner", "scientist", "philosopher", "painter",
                 "classical_composer", "explorer", "military_leader", "catholic_saint", "math_physics", "medicine",
                 "world_war_two", "space_exploration", "bible_character", "revolutionary", "royalty", "head_of_state",
                 "religious_figure", "killed", "brazil_history"],
    "Personalidades mundiais": ["writer", "activist", "nobel_winner", "world_cup_winner", "royalty", "british_royal", "chef",
                                "philosopher", "painter", "space_exploration", "journalist", "mental_health", "film_creator",
                                "religious_figure", "singer", "actor", "presenter", "athlete", "head_of_state", "scientist"],
    "Tecnologia e negócios": ["technology_company_founder", "software_company_founder", "social_network_founder",
                              "ecommerce_founder", "hardware_company", "luxury_goods_leader", "founded_outside_us", "billionaire",
                              "finance_business", "retail_business", "food_business", "car_business", "media_business",
                              "ai_business", "games_business", "family_heir", "shark_tank", "presenter", "singer", "writer"],
    "Moda e reality": ["fashion_model", "kardashian_family", "beauty_brand_founder", "fashion_brand_owner", "lifestyle_brand",
                       "reality_tv", "reality_winner", "a_fazenda", "bbb_participant", "victorias_secret", "fashion_designer",
                       "beauty_queen", "singer", "actor", "presenter", "businessperson", "comedian"],
    "Criadores digitais": ["youtube_origin", "comedy_content", "beauty_content", "gaming_content", "sports_content",
                           "education_content", "music_content", "commentary_content", "philanthropy_content", "twitch_origin",
                           "creator_podcaster", "creator_tiktok_origin", "creator_engineer", "kids_content", "fitness_content",
                           "finance_content", "cooking_content", "vlog_content", "instagram_origin", "free_fire", "minecraft",
                           "dance_content", "travel_content", "science_content", "popculture_content", "pranks_content",
                           "family_channel", "comedian", "presenter", "singer", "actor", "businessperson", "reality_tv"],
    "Animais": ANIMAL_BASE + [
        "animal_classe_ave", "animal_classe_reptil", "animal_classe_anfibio", "animal_classe_peixe", "animal_classe_inseto",
        "animal_classe_aracnideo", "animal_classe_molusco_crustaceo", "animal_dinossauro", "animal_extinto", "animal_voa",
        "animal_vive_agua", "animal_mar", "animal_quatro_patas", "animal_sem_patas", "animal_pelos", "animal_casco_duro",
        "animal_chifres", "animal_listras", "animal_manchas", "animal_colorido", "animal_pescoco_comprido",
        "animal_rabo_comprido", "animal_espinhos", "animal_presas", "animal_bico", "animal_maior_pessoa", "animal_cabe_mao",
        "animal_domestico", "animal_fazenda", "animal_brasil", "animal_africa", "animal_australia", "animal_asia",
        "animal_gelo", "animal_deserto", "animal_floresta", "animal_venenoso", "animal_perigoso", "animal_grupo",
        "animal_sobe_arvores", "animal_pula", "animal_rapido", "animal_lento", "animal_praga", "animal_felino",
        "animal_canino", "animal_primata", "animal_roedor", "animal_marsupial", "animal_barulho",
    ],
}

NEW = {
    "athlete": "É ou foi atleta profissional?", "band_member": "Faz ou fez parte de uma banda, dupla ou grupo musical?",
    "comedian": "É conhecido por fazer humor?", "journalist": "É jornalista?", "news_anchor": "Apresentou telejornal?",
    "sports_tv": "Trabalha ou trabalhou com esporte na TV?", "businessperson": "É conhecido principalmente como empresário ou empresária?",
    "religious_figure": "É conhecido pela atuação religiosa?", "talent_judge": "Foi jurado de programa de talentos na TV?",
    "child_star": "Ficou famoso ainda criança?", "soap_opera": "Atuou em novelas?", "soap_lead": "Foi protagonista de novela?",
    "soap_villain": "Ficou famoso por um papel de vilão?", "tv_globo": "Fez sucesso na TV Globo?", "tv_sbt": "Trabalhou no SBT?",
    "tv_record": "Trabalhou na Record?", "tv_band": "Trabalhou na Band?", "kids_tv": "Fez programa ou novela infantil?",
    "auditorium_show": "Apresentou programa de auditório?", "cooking_tv": "Ficou conhecido pela culinária?",
    "malhacao": "Atuou em Malhação?", "brazil_film": "Atuou em filme brasileiro de sucesso?",
    "bbb_participant": "Participou do Big Brother Brasil?", "comedy_show": "Fez parte de um programa de humor na TV?",
    "sitcom": "Ficou famoso em série de comédia?", "marvel": "Atuou em filme ou série da Marvel?",
    "dc_comics": "Atuou em filme ou série da DC, como Batman ou Superman?", "horror_film": "Atuou em filme de terror famoso?",
    "harry_potter": "Atuou em Harry Potter?", "star_wars": "Atuou em Star Wars?", "romance_film": "Ficou famoso em filme romântico?",
    "fantasy_series": "Atuou em obra de fantasia, vampiros ou zumbis?", "netflix_star": "Estrelou série ou filme da Netflix?",
    "disney_star": "Começou ou ficou famoso em produção da Disney?", "bond_film": "Atuou em filme do James Bond?",
    "martial_arts": "É conhecido por artes marciais nos filmes?", "classic_cinema": "Já fazia sucesso antes de 1970?",
    "latin_tv": "Ficou famoso em novela ou série mexicana ou latina?", "rock_music": "É conhecido pelo rock?",
    "metal_music": "É conhecido pelo heavy metal?", "electronic_music": "É DJ ou faz música eletrônica?",
    "classical_music": "É da música clássica ou da ópera?", "jazz_soul": "É conhecido pelo jazz, soul ou blues?",
    "reggae_music": "É conhecido pelo reggae?", "lead_singer": "É ou foi vocalista de uma banda famosa?",
    "plays_guitar": "É conhecido por tocar guitarra?", "plays_piano": "É conhecido por tocar piano?",
    "plays_drums": "É baterista?", "grammy_international": "Ganhou um Grammy?",
    "talent_show": "Ficou famoso em show de talentos na TV?", "kdrama_actor": "Atua em doramas?",
    "red_velvet_member": "É integrante do Red Velvet?", "nct_member": "É integrante do NCT?",
    "seventeen_member": "É integrante do SEVENTEEN?", "txt_member": "É integrante do TXT?",
    "enhypen_member": "É integrante do ENHYPEN?", "itzy_member": "É integrante do ITZY?",
    "le_sserafim_member": "É integrante do LE SSERAFIM?", "newjeans_member": "É integrante do NewJeans?",
    "got7_member": "É integrante do GOT7?", "mamamoo_member": "É integrante do MAMAMOO?",
    "girls_generation_member": "É ou foi integrante do Girls' Generation?", "super_junior_member": "É integrante do Super Junior?",
    "ateez_member": "É integrante do ATEEZ?", "babymonster_member": "É integrante do BABYMONSTER?",
    "group_leader": "É líder do grupo?", "kpop_maknae": "É a pessoa mais nova do grupo?",
    "main_vocalist": "É vocalista principal?", "volleyball": "É do vôlei?", "beach_volleyball": "Joga vôlei de praia?",
    "swimming": "É da natação?", "gymnastics": "É da ginástica?", "athletics": "É do atletismo?", "surf": "É do surfe?",
    "skate": "É do skate?", "mma": "Luta ou lutou no UFC?", "boxing": "É do boxe?", "judo": "É do judô?",
    "formula_one": "Corre ou correu na Fórmula 1?", "futsal": "É do futsal?", "winter_sports": "É de um esporte de inverno?",
    "wwe": "É da luta livre, como a WWE?", "esports": "Compete em jogos eletrônicos?",
    "paralympic": "É atleta paralímpico?", "grand_slam": "Venceu um Grand Slam de tênis?",
    "olympic_gold": "Ganhou ouro olímpico?", "world_champion": "Foi campeão mundial?", "sports_coach": "É ou foi técnico?",
    "football_coach": "É ou foi técnico de futebol?", "football_pundit": "Virou comentarista ou apresentador depois de jogar?",
    "champions_winner": "Venceu a Liga dos Campeões da UEFA?", "libertadores_winner": "Venceu a Copa Libertadores?",
    "economist": "Tem formação em Economia?", "brazil_governor": "Foi governador de um estado brasileiro?",
    "brazil_senator": "Foi senador no Brasil?", "brazil_deputy": "Foi deputado federal no Brasil?",
    "brazil_mayor": "Foi prefeito de uma capital brasileira?", "brazil_minister": "Foi ministro do governo brasileiro?",
    "stf_judge": "É ou foi ministro do Supremo Tribunal Federal?", "party_pt": "É ou foi filiado ao PT?",
    "party_pl": "É ou foi filiado ao PL?", "party_psdb": "É ou foi filiado ao PSDB?", "party_mdb": "É ou foi filiado ao MDB ou PMDB?",
    "ran_president": "Já foi candidato à Presidência do Brasil?", "bolsonaro_family": "É da família Bolsonaro?",
    "prime_minister": "Foi primeiro-ministro?", "royalty": "É ou foi rei, rainha, príncipe ou princesa?",
    "impeached": "Sofreu impeachment?", "fame_before_politics": "Ficou famoso na TV ou na internet antes da política?",
    "philosopher": "É conhecido como filósofo?", "painter": "É conhecido como pintor ou escultor?",
    "classical_composer": "É compositor de música clássica?", "explorer": "É conhecido por viagens e descobrimentos?",
    "military_leader": "Comandou exércitos ou batalhas?", "catholic_saint": "É considerado santo pela Igreja Católica?",
    "math_physics": "É conhecido pela matemática ou pela física?", "medicine": "É conhecido pela medicina ou biologia?",
    "world_war_two": "Teve papel na Segunda Guerra Mundial?", "space_exploration": "É conhecido pela astronomia ou exploração espacial?",
    "bible_character": "Aparece na Bíblia?", "revolutionary": "Participou de uma revolução ou revolta?",
    "killed": "Foi assassinado ou executado?", "brazil_history": "Faz parte da história do Brasil?",
    "british_royal": "É da família real britânica?", "chef": "É chef de cozinha?",
    "mental_health": "É conhecido pela psicologia ou autoajuda?", "film_creator": "Criou filmes, desenhos ou personagens famosos?",
    "billionaire": "É ou foi bilionário?", "finance_business": "É conhecido por bancos ou investimentos?",
    "retail_business": "É conhecido por uma rede de lojas?", "food_business": "É conhecido por uma marca de comida ou bebida?",
    "car_business": "É conhecido por uma montadora de carros?", "media_business": "É dono de empresa de TV, jornal ou filmes?",
    "ai_business": "É conhecido por trabalhar com inteligência artificial?", "games_business": "É conhecido por criar jogos?",
    "family_heir": "Herdou a empresa da família?", "shark_tank": "Participou do Shark Tank?",
    "reality_winner": "Venceu um reality show?", "a_fazenda": "Participou de A Fazenda?",
    "victorias_secret": "Desfilou para a Victoria's Secret?", "fashion_designer": "É estilista?", "beauty_queen": "Foi miss?",
    "kids_content": "Faz conteúdo para crianças?", "fitness_content": "Fala de academia ou vida fitness?",
    "finance_content": "Fala de dinheiro ou investimentos?", "cooking_content": "Faz vídeos de culinária?",
    "vlog_content": "Mostra o dia a dia da família ou da vida pessoal?", "instagram_origin": "Ficou famoso no Instagram?",
    "free_fire": "Ficou famoso jogando Free Fire?", "minecraft": "Ficou famoso jogando Minecraft?",
    "dance_content": "Ficou famoso dançando?", "travel_content": "Faz conteúdo de viagens?",
    "science_content": "Fala de ciência ou curiosidades?", "popculture_content": "Fala de filmes, séries ou cultura pop?",
    "pranks_content": "Faz desafios ou pegadinhas?", "family_channel": "Tem canal em casal, com irmãos ou em família?",
    "genre_forro": "É conhecido pelo forró ou piseiro?", "genre_gospel": "Canta música gospel ou religiosa?",
    "genre_brega": "É conhecido pelo brega ou arrocha?",
    "animal_classe_ave": "É uma ave?", "animal_classe_reptil": "É um réptil?", "animal_classe_anfibio": "É um anfíbio, como o sapo?",
    "animal_classe_peixe": "É um peixe?", "animal_classe_inseto": "É um inseto?",
    "animal_classe_aracnideo": "É uma aranha ou parente dela?",
    "animal_classe_molusco_crustaceo": "É um crustáceo ou molusco, como caranguejo, polvo ou caracol?",
    "animal_dinossauro": "É um dinossauro?", "animal_extinto": "É um animal extinto?", "animal_voa": "Ele voa?",
    "animal_vive_agua": "Vive a maior parte do tempo na água?", "animal_mar": "Vive no mar?",
    "animal_quatro_patas": "Anda sobre quatro patas?", "animal_sem_patas": "Não tem patas?",
    "animal_pelos": "Tem o corpo coberto de pelos?", "animal_casco_duro": "Tem casco, carapaça ou concha?",
    "animal_chifres": "Tem chifres?", "animal_listras": "Tem listras?", "animal_manchas": "Tem manchas ou pintas?",
    "animal_colorido": "Tem cores bem vivas?", "animal_pescoco_comprido": "Tem o pescoço comprido?",
    "animal_rabo_comprido": "Tem o rabo comprido?", "animal_espinhos": "Tem espinhos no corpo?",
    "animal_presas": "Tem dentes ou presas grandes e aparentes?", "animal_bico": "Tem bico?",
    "animal_maior_pessoa": "É maior que uma pessoa adulta?", "animal_cabe_mao": "Cabe na palma da mão?",
    "animal_domestico": "É comum ter em casa como bicho de estimação?", "animal_fazenda": "É criado em fazendas?",
    "animal_brasil": "Vive solto na natureza do Brasil?", "animal_africa": "Vive na natureza da África?",
    "animal_australia": "Vive na natureza da Austrália?", "animal_asia": "Vive na natureza da Ásia?",
    "animal_gelo": "Vive em lugares muito frios, com gelo ou neve?", "animal_deserto": "Vive no deserto?",
    "animal_floresta": "Vive em florestas?", "animal_venenoso": "Tem veneno ou ferrão?",
    "animal_perigoso": "Pode ser perigoso para as pessoas?", "animal_grupo": "Costuma viver em bandos ou grupos?",
    "animal_sobe_arvores": "Sobe em árvores?", "animal_pula": "Se desloca pulando?",
    "animal_rapido": "É conhecido por ser muito rápido?", "animal_lento": "É conhecido por ser lento?",
    "animal_praga": "É considerado uma praga nas casas ou plantações?", "animal_felino": "É um felino, parente do gato?",
    "animal_canino": "É parente do cachorro?", "animal_primata": "É um macaco ou parente dele?",
    "animal_roedor": "É um roedor, parente do rato?", "animal_marsupial": "Carrega os filhotes em uma bolsa?",
    "animal_barulho": "É conhecido pelo som ou canto que faz?",
}


def existing_texts() -> dict[str, str]:
    texts: dict[str, str] = {}
    for name in ("knowledge.json", "character-expansion.json"):
        for question in json.loads((KB / name).read_text(encoding="utf-8"))["questions"]:
            texts.setdefault(question["attribute"], question["text"])
    return texts


def main() -> None:
    existing = existing_texts()
    vocab: dict[str, dict[str, str]] = {}
    missing = []
    for category, names in CATS.items():
        vocab[category] = {}
        for name in names:
            text = existing.get(name) or NEW.get(name)
            if text is None:
                missing.append(f"{category}:{name}")
            else:
                vocab[category][name] = text
    if missing:
        raise SystemExit(f"sem texto para: {missing}")
    OUT.write_text(json.dumps(vocab, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    reused = sorted({n for names in CATS.values() for n in names if n in existing})
    print(f"categorias: {len(vocab)}; etiquetas por categoria: {{{', '.join(f'{k}: {len(v)}' for k, v in vocab.items())}}}")
    print(f"etiquetas que reaproveitam perguntas existentes: {len(reused)}")


if __name__ == "__main__":
    main()
