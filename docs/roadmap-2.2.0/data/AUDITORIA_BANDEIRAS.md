# Auditoria de bandeiras (2.2.0)

Arquivo auditado: `docs/roadmap-2.2.0/data/bandeiras.json` (120 países). A pasta `docs/roadmap-2.2.0/` é inteira não versionada, então não há diff do git: o original foi comparado campo a campo antes da alteração.

## 1. Verificado, sem mudança

- 120 itens; `iso` e `nomePt` únicos.
- Todos os 120 códigos ISO estão na tabela ISO 3166-1 (249 códigos, `/usr/share/zoneinfo/iso3166.tab`).
- Emoji derivado do ISO (dois regional indicators): os 120 existem na lista de 258 bandeiras RGI (dados de emoji do CLDR em `/usr/share/ibus/dicts/emoji-en.dict`). Nenhum código é bloqueado pelo validador (sem XK, sem território sem bandeira própria).
- `nomePt`: os 120 estão corretos, como nome oficial ou como uso comum em PT-BR. Nenhuma troca.
- `dificuldade` (40 / 50 / 30) não foi alterada.
- Validação com o próprio conversor do repositório (`tools/roadmap_convert.py`, função `converter_bandeiras` e `validar_colecao`, em memória, sem gravar em `build/`): 0 erros, 0 avisos. Isso inclui colisão de nomes e aliases e spoiler (nome do próprio país dentro das dicas).
- Pares que a SPECS exige separar estão nas duas direções: Indonésia ↔ Mônaco e Romênia ↔ Chade.
- Todos os códigos em `similares` existem na lista, e nenhum país aponta para si mesmo.

## 2. Correções aplicadas

### 2.1 Aliases (17 países)

- **Estados Unidos:** "estados unidos" não foi incluído, porque já é o `nomePt` e a comparação ignora acento. Acrescentado "united states of america".
- **Países Baixos:** acrescentados "holland" e "reino dos paises baixos". "holanda" mantido.
- **Reino Unido:** "gra bretanha" (erro de digitação) trocado por "grã-bretanha". Ver decisão 3.3.
- **Rússia:** "federacao russa". **Coreia do Sul:** "republica da coreia". **Coreia do Norte:** nome oficial completo.
- **RDC:** "rd congo" e "drc".
- **Turquia:** "turkiye". "turquia" não precisou de alias: já é o `nomePt`.
- **Vietnã:** "viet nam". **Emirados:** "emirados arabes". **Taiwan:** "formosa". **China:** "republica popular da china". **Irã:** "persia". **Mianmar:** "burma". **Samoa:** "samoa ocidental". **Mônaco:** "principado de monaco". **El Salvador:** "salvador" (ver decisão 3.3).

### 2.2 Continente (81 itens)

- Rótulos com acento de PT-BR: "América", "Ásia", "África". Europa e Oceania já estavam certos.
- Motivo: a tela mostra `extras.categoria_original` (ESQUEMA_UNICO, seção 4). Sem acento, apareceria "Asia" e "Africa" para o jogador.
- A slug gerada pelo conversor não muda (`america`, `asia`, `africa`).
- Transcontinentais: ver decisão 3.2.

### 2.3 Dicas (15 países, 21 trechos)

Erros de fato:
- **Etiópia:** "só foi ocupada... nos anos 1930" virou "nunca foi colonizada, com exceção de uma ocupação italiana entre 1936 e 1941". A Itália ocupou o país só de 1936 a 1941.
- **Países Baixos:** "grande parte do território abaixo do nível do mar" virou "cerca de um quarto". A conta correta é próxima de 26%.
- **Cazaquistão:** a dica dizia "maior país sem litoral" e, na sequência, "tem litoral no Mar Cáspio", o que se contradiz. Agora: "sem saída para o oceano" e "parte da costa no Mar Cáspio, que é um lago salgado".
- **Namíbia:** Sossusvlei é uma depressão dentro do Deserto do Namibe. A dica agora cita o Namibe.
- **Samoa:** "perto da Polinésia" virou "na Polinésia", porque o país fica nela.
- **Papua-Nova Guiné:** "Porto Moresby" virou "Port Moresby" (nome usado em PT-BR).
- **Kiribati:** "Tarawa Sul" virou "Tarawa do Sul".
- **El Salvador:** a 3ª dica não dava nenhuma informação útil. Agora: "a capital fica na região central do país".

Progressão (dica 1 vaga, dica 3 mais específica):
- **Gana:** a 1ª dica (Lago Volta) era mais específica que a 3ª (capital). Reordenado: costa do Golfo da Guiné, Lago Volta, independência e capital.
- **Costa do Marfim:** a 1ª dica (maior produtor de cacau) era específica demais. Reordenado.
- **Guatemala:** a 3ª dica era mais vaga que a 2ª (Tikal). Agora: vulcões ativos e capital num vale.
- **Panamá:** a 3ª dica não dava a capital. Não é possível citar "Cidade do Panamá" porque o validador acusa spoiler, já que o nome do país aparece dentro. Usado "a capital, a maior cidade do país, fica na costa do Pacífico".
- **Singapura:** a 3ª dica era "sua única grande cidade também é a capital". Agora: "o país inteiro é uma só cidade, que também é a capital" (sem citar o nome, que seria spoiler).
- **Zâmbia:** a 2ª dica (Cataratas Vitória) é compartilhada com o Zimbábue, e a confusão é previsível. Trocada pelo Copperbelt, região de cobre.
- **Israel:** a 3ª dica não dava a capital e era mais vaga que a 2ª. Agora: Mar Morto (ponto mais baixo da superfície terrestre) na 2ª, e a capital Jerusalém na 3ª.

As outras 105 dicas foram conferidas e mantidas.

### 2.4 Similares (82 de 120 mudaram)

Critério: semelhança visual (cores, disposição das faixas, emblema). A lista antiga tinha muitos pares sem relação visual, como Brasil com Bolívia, Etiópia e Senegal.

Exemplos:
- **Brasil:** ET, SB (verde, amarelo e azul).
- **Mali:** SN, CM (faixas verticais verde, amarelo e vermelho). Antes tinha Bélgica e Romênia.
- **Alemanha:** UG, AO (preto, vermelho e amarelo/dourado). Antes tinha Hungria.
- **Japão:** BD, KR. Polônia saiu.
- **Suécia:** FI, UA, IS (azul com cruz nórdica e azul/amarelo). Barbados saiu.
- Pares novos fortes: Peru ↔ Canadá; Áustria ↔ Letônia; Polônia ↔ Mônaco; Indonésia ↔ Singapura; Chile ↔ República Tcheca; Haiti ↔ República Dominicana; Tunísia ↔ Turquia; Myanmar ↔ Etiópia; Namíbia ↔ Tanzânia; Ilhas Salomão ↔ Ruanda (faixa diagonal).
- Os pares Union Jack (Austrália, Nova Zelândia, Fiji, Reino Unido) ficaram agrupados.

Os similares foram julgados pelo desenho das bandeiras, não por comparação com as imagens dos assets. Ver decisão 3.1.

### 2.5 Campos novos (120 itens)

- `capital` (PT-BR) em todos.
- `coresDaBandeira` (lista PT-BR) em todos. Serve também à descrição neutra de acessibilidade prevista na SPECS, por exemplo "três faixas horizontais: vermelha, amarela e verde".
- Ordem das chaves: `iso`, `nomePt`, `aliases`, `continente`, `dificuldade`, `dicas`, `similares`, `capital`, `coresDaBandeira`.

## 3. Decisões pendentes

### 3.1 Motor e similares

- **Regra de opções conflita entre os documentos.** SPECS (seção 1): 1 certa, 2 do mesmo continente e 1 de outro continente, com distratores do mesmo nível. PLANO (seção 3.3): 3 distratores da mesma região no nível 2 e 3, e do mundo no nível 1. Escolher uma.
- **Similares cruzam continente e nível.** Exemplos: Polônia ↔ Indonésia (Europa e Ásia); Brasil (nível 1) ↔ Etiópia (nível 2). Se o motor filtrar por nível e continente, alguns pares somem. Decidir se o `similares` é pool de candidatos ou lista fechada.
- **Similares não são simétricos:** 66 arestas não têm volta. Decidir se o motor simetriza.
- **Conferir visualmente** os pares contra os SVG (meta de 195) antes de publicar. A revisão foi feita pelo desenho conhecido das bandeiras.

### 3.2 Continente de países transcontinentais (escolhas feitas, confirmar)

- **Rússia: Europa.** Capital e a maior parte da população ficam no lado europeu, mas a maior parte da área é asiática.
- **Turquia: Ásia.** Quase toda a área fica na Anatólia. A Trácia é europeia.
- **Cazaquistão: Ásia.** Parte do país, a oeste dos Urais, fica na Europa.
- **Egito: África.** O Sinai fica na Ásia.
- **Indonésia: Ásia.** Parte da Nova Guiné fica na Oceania.

### 3.3 Nomes, aliases e capitais com ressalva

- **Bolívia:** capital com duas sedes. O campo traz La Paz (sede do governo). Sucre é a capital constitucional.
- **África do Sul:** campo traz Pretória (executiva). Cidade do Cabo (legislativa) e Bloemfontein (judiciária) ficam de fora.
- **Países Baixos:** campo traz Amsterdã. A sede do governo é Haia, citada na dica 3.
- **Costa do Marfim:** campo traz Yamoussoukro (capital oficial). Abidjan é a maior cidade.
- **Israel:** campo traz Jerusalém, capital declarada por Israel. Essa capital não é reconhecida por grande parte da comunidade internacional, e muitas embaixadas ficam em Tel Aviv. Decidir a resposta oficial do jogo.
- **Ucrânia:** campo traz "Kiev", forma usual em PT-BR. A grafia oficial é "Kyiv". Confirmar.
- **Alias "grã-bretanha"** para o Reino Unido: Grã-Bretanha é a ilha, e o Reino Unido inclui a Irlanda do Norte. Mantido como alias coloquial. Remover se o jogo for rigoroso.
- **Alias "salvador"** para El Salvador: é também o nome de uma cidade brasileira. Mantido por ser uso comum. Remover se houver confusão.

### 3.4 Países fora da lista

- A SPECS manda decidir se entram Palestina, Kosovo, Taiwan e Vaticano antes de montar o conteúdo.
- Taiwan já está no catálogo.
- Palestina, Kosovo e Vaticano ficam fora. Kosovo (XK) é bloqueado pelo validador de ISO, de qualquer forma.

### 3.5 Conversor e esquema

- `tools/roadmap_convert.py` ignora `capital` e `coresDaBandeira`. O ESQUEMA_UNICO (seção 6, item 2) pede `extras.capital` ou sair da regra. O conversor não foi alterado, porque está fora do escopo.
- Sem o mapeamento, a capital não chega ao app, e a descrição de acessibilidade também não.

### 3.6 Fatos a conferir por humano antes de publicar

- Verificação feita por conhecimento e dados locais (ISO e RGI), sem fonte externa. Não houve pesquisa na web.
- Números a confirmar: 8,5 milhões de km² (Brasil), 14 departamentos (El Salvador), mais de 7 mil ilhas (Filipinas), cerca de 700 ilhas e cayos (Bahamas), cerca de 730 km² (Singapura), 11 fusos (Rússia), 1804 (Haiti), 1914 (canal do Panamá), 1948 (Costa Rica sem exército), 1957 (Gana), 1936 a 1941 (Etiópia).
