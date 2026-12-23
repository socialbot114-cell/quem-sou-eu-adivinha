# Auditoria de filmes (roadmap 2.2.0)

Arquivo revisado: `docs/roadmap-2.2.0/data/filmes.json` (150 filmes). Esquema, chaves e ordem dos campos mantidos. JSON validado.

## Resumo

- Alterações de campo: **49** (emojis: 18, dicas: 7, gênero: 1, ano: 1, aliases acrescentados: 22).
- Filmes com alguma alteração: **36** de 150.
- Status: revisão única, feita por IA. O SPECS pede dois revisores. A revisão cruzada humana continua pendente (ver seção de decisões).

## Como foi checado

- **Emojis:** script que compara os três níveis de todos os pares de filmes. Corrigidos todos os pares em que o nível 1 de um filme tinha 2 ou mais emojis em comum com o nível 1 de outro. Pares de continuação ou de mesmo tema (ex.: Tropa de Elite 1 e 2) que só dividem 1 emoji foram mantidos.
- **Dica:** palavra-chave do título (forma plural ou singular incluída) e erros factuais. Sinônimos gerais e números comuns ("sete", "história", "aves", "comum") foram mantidos, porque descrevem a premissa e não entregam o título.
- **Ano e gênero:** conferidos por conhecimento de referência. Pesquisa web apenas para Pixote (ano) e Turma da Mônica (morango no enredo).
- **Aliases:** acrescentadas variações comuns (abreviações, título pop, título brasileiro de lançamento, título inglês). Script confirmou que nenhum alias colide com outro filme.
- **Alternativas:** conferidas apenas quanto a existência no arquivo, tamanho 3 e não repetição. Não foram auditadas por dificuldade ou gênero.

## Correções de emojis (antes e depois)

| Filme | Antes (n1 / n2 / n3) | Depois (n1 / n2 / n3) | Motivo |
|---|---|---|---|
| A Origem | 🌀 🛌 🏙 / 🌀 🛌 🏙 🔫 🧠 / 🌀 🛌 🏙 🔫 🧠 🎯 | 🛌 🧠 🌀 / 🌀 🛌 🏙 🔫 🧠 / 🌀 🛌 🏙 🔫 🧠 🎯 | n1 dividia 🌀🏙 com Um Corpo que Cai. n1 passa a 🛌🧠🌀 (cama, mente, espiral). Continua contida na n2. |
| Carandiru | 🧱 🔒 🚪 / 🧱 🔒 ⚽ 🩺 / 🧱 🔒 🩺 🦠 🏥 🎶 | 🩺 🔒 🚪 / 🩺 🔒 🚪 🧱 ⚽ / 🧱 🔒 🩺 🦠 🏥 🎶 | n1 dividia 🧱🔒 com Um Sonho de Liberdade. n1 passa a 🩺 (médico, do enredo). n2 agora contém a n1 (🚪 incluído). |
| Cazuza - O Tempo Não Para | 🎤 🎸 🌹 / 🎤 🎸 🌹 💔 🎶 / 🎤 🎸 🌹 💔 🎶 🌟 | 🌹 💔 🎶 / 🎤 🎸 🌹 💔 🎶 / 🎤 🎸 🌹 💔 🎶 🌟 | n1 dividia 🎤🎸 com Bohemian Rhapsody. n1 passa a 🌹💔🎶. Contida na n2. |
| Gravidade | 🌍 🚀 🌑 / 🌍 🚀 🌑 👩 🔧 / 🌍 🚀 🌑 👩 🔧 🆘 | 🌍 👩 🔧 / 🌍 🚀 🌑 👩 🔧 / 🌍 🚀 🌑 👩 🔧 🆘 | n1 dividia 🚀🌑 com Alien. n1 passa a 🌍👩🔧 (Terra, astronauta, reparo). Contida na n2. |
| Homem-Aranha: Sem Volta Para Casa | 🦸 🌀 🎭 / 🦸 🌀 🎭 🧙 🌃 / 🦸 🌀 🎭 🧙 🌃 🔮 | 🦸 🧙 🎭 / 🦸 🌀 🎭 🧙 🌃 / 🦸 🌀 🎭 🧙 🌃 🔮 | n1 dividia 🦸🌀 com Aranhaverso. n1 passa a 🦸🧙🎭 (herói, mago, identidade). Contida na n2. |
| Interestelar | 🌌 🚀 🪐 / 🌌 🚀 🪐 🌊 ⏳ / 🌌 🚀 🪐 🌊 ⏳ 🧑 | 🪐 ⏳ 🚀 / 🌌 🚀 🪐 🌊 ⏳ / 🌌 🚀 🪐 🌊 ⏳ 🧑 | n1 dividia 🌌🚀 com 2001. n1 passa a 🪐⏳🚀 (planeta, tempo, nave). Contida na n2. |
| Jogos Vorazes | 🏹 🔥 🦆 / 🏹 🔥 🦆 🌲 🌍 / 🏹 🔥 🦆 🌲 🌍 💀 | 🏹 🔥 🐦 / 🏹 🔥 🐦 🌲 🌍 / 🏹 🔥 🐦 🌲 🌍 💀 | 🦆 (pato) não representa o tordo-zombeteiro, pássaro símbolo da franquia. Trocado por 🐦 nas três linhas. |
| Os Infiltrados | 🚔 🔫 🐀 / 🚔 🔫 🐀 🏙 🩸 / 🚔 🔫 🐀 🏙 🩸 🚓 | 🐀 🎭 🩸 / 🐀 🎭 🩸 🚔 🏙 / 🚔 🔫 🐀 🏙 🩸 🚓 | n1 dividia 🚔🔫 com Pixote. n1 passa a 🐀🎭🩸 (toupeira, disfarce, violência). n2 agora contém a n1. |
| Procurando Nemo | 🐠 🌊 🦈 / 🐠 🌊 🦈 🐢 🐡 / 🐠 🌊 🦈 🐢 🐡 🐙 | 🐠 🌊 🐢 / 🐠 🌊 🦈 🐢 🐡 / 🐠 🌊 🦈 🐢 🐡 🐙 | n1 dividia 🦈🌊 com Tubarão. n1 passa a 🐢 (tartaruga Crush, presença marcante do filme). |
| Top Gun: Maverick | 🛫 🏍 🔥 / 🛫 🏍 🔥 🌅 🎯 / 🛫 🏍 🔥 🌅 🎯 🥇 | 🛫 🔥 🌅 / 🛫 🏍 🔥 🌅 🎯 / 🛫 🏍 🔥 🌅 🎯 🥇 | n1 dividia 🛫🏍 com Top Gun (1986). n1 passa a 🛫🔥🌅 (jato, fogo, pôr do sol). Contida na n2. |
| Tropa de Elite 2 | 🔫 🚔 🌃 / 🔫 🚔 🌃 💰 🪖 / 🔫 🚔 🌃 💰 🪖 🏢 | 🪖 💰 🌃 / 🔫 🚔 🌃 💰 🪖 / 🔫 🚔 🌃 💰 🪖 🏢 | n1 dividia 🔫🚔 com Pixote e Os Infiltrados. n1 passa a 🪖💰🌃 (milícia, políticos corruptos, noite). |
| Turma da Mônica: Laços | 🐰 🐕 🍓 / 🐰 🐕 🍓 🌳 🧼 / 🐰 🐕 🍓 🌳 🧼 🪁 | 🐰 🐕 🍉 / 🐰 🐕 🍉 🌳 🧼 / 🐰 🐕 🍉 🌳 🧼 🪁 | 🍓 não tem relação localizada com o filme (pesquisa web não achou morango). Trocado por 🍉, que aparece no pôster da Magali. Nas três linhas. Confirmar. |

## Correções de dicas (antes e depois)

| Filme | Antes | Depois | Motivo |
|---|---|---|---|
| Dona Flor e Seus Dois Maridos | Uma quituteira baiana fica viúva de um marido boêmio que, depois de morto, volta para as noites de amor. | Uma quituteira baiana fica viúva de um homem boêmio que, depois de morto, volta para as noites de amor. | "marido" é a forma singular de "Maridos", palavra do título. Trocado por "homem". |
| Ghost - Do Outro Lado da Vida | Um artista assassinado continua por perto e tenta proteger a namorada, usando uma médium para se comunicar com ela. | Um banqueiro assassinado continua por perto e tenta proteger a namorada, usando uma médium para se comunicar com ela. | Erro factual. Sam Wheat é banqueiro, não artista. |
| O Rei Leão | Um filhote de leão deixa o reino depois de uma tragédia e só volta para reivindicar seu lugar no trono. | Um filhote da savana deixa o reino depois de uma tragédia e só volta para reivindicar seu lugar no trono. | A dica entregava a palavra-chave do título ("leão"). Trocado por "savana". |
| O Senhor dos Anéis: A Sociedade do Anel | Um pequeno habitante da Terra Média recebe a missão de levar um anel poderoso até um vulcão para destruí-lo. | Um pequeno habitante da Terra Média recebe a missão de levar um objeto de poder imenso até um vulcão para destruí-lo. | "anel" é a palavra-chave do título. Trocado por "objeto de poder imenso". |
| Piratas do Caribe: A Maldição do Pérola Negra | Um capitão excêntrico e um jovem ferreiro enfrentam uma maldição que transforma os tripulantes em esqueletos. | Um capitão excêntrico e um jovem ferreiro enfrentam um feitiço que transforma os tripulantes em esqueletos. | "maldição" é a palavra-chave do título. Trocado por "feitiço". |
| Se Eu Fosse Você | Um casal em crise acorda com as personalidades trocadas e precisa entender a rotina um do outro. | Um casal em crise acorda com os corpos trocados e precisa entender a rotina um do outro. | Erro factual. No filme há troca de corpos, não de personalidades. |
| Vidas Secas | Uma família de retirantes nordestinos enfrenta a seca, a fome e a perda do cachorro que os acompanha na jornada. | Uma família de retirantes nordestinos enfrenta a estiagem, a fome e a perda do cachorro que os acompanha na jornada. | "seca" é a forma singular de "Secas", palavra do título. Trocado por "estiagem". |

## Correções de gênero e ano

| Filme | Campo | Antes | Depois | Motivo |
|---|---|---|---|---|
| Harry Potter e a Pedra Filosofal | genero | Aventura | Fantasia | Mesmo gênero de O Senhor dos Anéis no banco. |
| Pixote - A Lei do Mais Fraco | ano | 1981 | 1980 | Estreia brasileira em 26/09/1980 (Wikipedia em inglês e fontes acadêmicas). Algumas fontes dão 1981. Ver decisões. |

## Aliases acrescentados

| Filme | Aliases acrescentados | Motivo |
|---|---|---|
| Batman - O Cavaleiro das Trevas | "batman", "cavaleiro das trevas" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| Como Treinar o Seu Dragão | "como treinar seu dragao" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| De Volta para o Futuro | "de volta pro futuro" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| Harry Potter e a Pedra Filosofal | "pedra filosofal" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| Homem-Aranha no Aranhaverso | "aranhaverso" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| Homem-Aranha: Sem Volta Para Casa | "sem volta para casa" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| Jogos Vorazes | "hunger games" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| Lisbela e o Prisioneiro | "lisbela" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| Mad Max: Estrada da Fúria | "mad max" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| O Auto da Compadecida | "compadecida" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| O Exterminador do Futuro | "terminator" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| O Poderoso Chefão | "godfather" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| O Senhor dos Anéis: A Sociedade do Anel | "lotr" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| Quem Quer Ser um Milionário? | "slumdog" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| Star Wars: Uma Nova Esperança | "guerra nas estrelas" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| Top Gun: Maverick | "top gun 2" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| Tropa de Elite | "tropa 1" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| Tropa de Elite 2 | "tropa 2" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| Um Sonho de Liberdade | "shawshank" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| Velozes e Furiosos | "fast and furious" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |
| Vingadores: Ultimato | "vingadores 4" | Variação comum (abreviação, título pop, título de lançamento BR ou título inglês). |

## Decisões humanas pendentes

1. **Número de emojis no nível 3.** O SPECS diz "3 emojis na linha 1, depois +2 em cada linha seguinte", ou seja, 3 / 5 / 7. Os dados têm 3 / 5 / 6 em todos os 150 filmes. Escolher: passar o nível 3 para 7 emojis (150 edições) ou corrigir o SPECS.
2. **Linhas acumuladas ou substituídas.** Se a UI mostra as linhas somadas, cada nível deve conter o anterior. Hoje, 147 de 150 têm o nível 1 contido no nível 2, e 143 de 150 têm o nível 2 contido no nível 3. Exceções no nível 1: Central do Brasil, O Auto da Compadecida, O Pagador de Promessas. Exceções no nível 2: Cidade de Deus, Carandiru, O Auto da Compadecida, Dona Flor e Seus Dois Maridos, Bacurau, Lula, o Filho do Brasil, Os Infiltrados. Decidir o modelo antes de ajustar esses casos.
3. **Renderização de emojis sem apresentação emoji padrão.** Usados: 🍽 (Que Horas Ela Volta?), 🏍 (Top Gun x2), 🏔 (A Noviça Rebelde), 🏖 (Rio), 🏙 (11 filmes), 🏚 (Os Goonies, Os Miseráveis), 🏛 (Ben-Hur, Gladiador, Mulher-Maravilha), 👁 (Um Corpo que Cai). Testar no aparelho, ou trocar por equivalentes com apresentação emoji padrão.
4. **Shrek, 🐴 no nível 1.** 🐴 é cavalo, mas o personagem é um burro. 🫏 existe, mas exige iOS 17 ou superior. Confirmar a versão mínima do app antes de trocar. Não alterado.
5. **Pixote, ano.** Alterado para 1980 pela estreia brasileira. Algumas fontes, como Filmweb e IMDb em data de lançamento EUA, dão 1981. Confirmar a convenção (estreia ou lançamento).
6. **Turma da Mônica: Laços, 🍉.** O morango não foi achado em nenhuma fonte consultada. A troca por melancia se apoia no pôster. Confirmar com um revisor.
7. **Alias "indiana jones"** em Os Caçadores da Arca Perdida. É o nome da franquia, não do título. Mantido. Decidir se aceita.
8. **Sinônimos na dica.** Mantidos porque descrevem a premissa: "aves" (Os Pássaros), "combates" (Clube da Luta), "comum" (Os Normais), "história" (Forrest Gump), "sete" (Branca de Neve). Se a regra for proibir qualquer palavra do título, reescrever esses cinco.
9. **Revisão cruzada.** O SPECS exige dois revisores antes de publicar. Esta foi uma revisão só.

## Não verificado

- Os anos dos demais 148 filmes foram conferidos de memória. Só Pixote e Turma da Mônica foram pesquisados na web. Vale conferir no IMDb ou no Adorocinema antes de publicar.
- As alternativas (distratores) não foram auditadas por dificuldade ou gênero.
- Emojis não foram testados no aparelho. Ver decisão 3.
