# Sub-jogos com IA on-device (ideias para 2.6.0 em diante)

Status: documento de ideias, escrito em 2026-12-25 sobre o código do worktree `quem-sou-eu-apoio` (branch `release/2.5.0`, commit `646b21d`). Nada foi implementado nem commitado. Os números abaixo foram medidos nos arquivos do repositório.

Este documento só cobre sub-jogos novos em que a IA on-device é central. Para a IA que já existe, ver a seção 1. Para o plano de IA em geral, ver `PLANO_IA_LOCAL.md` (ele fica na pasta principal, `quem sou eu ?/docs/`, e não no worktree).

## 1. O que a IA já faz no código

| Onde | Chamadas | Papel | Sem IA |
|---|---|---|---|
| Impostor (`Spy/SpyGameView.swift`, `Spy/SpyGame.swift`) | `pickClue`, `reaction`, `answerQuestion`, `userReaction`, `botQuestion`, `defense`, `rephrase` | Bots escolhem pista, reagem, respondem e perguntam | Textos prontos do próprio motor |
| Modo clássico (`Views/GameViews.swift:662`) | `interpretAnswer` | Classifica resposta livre em uma de 5 opções | Botões de resposta |
| Onde Estou? (`Geo/GeoGameView.swift:596`) | `rephrase` | Reescreve pista | Pista original |
| Bandeiras, Filmes, Marcas (`SubGame/SubGameNarrator.swift`) | `line` | Frase de início, acerto, erro, vitória e derrota | Texto que o chamador passa |

Código sem nenhuma chamada fora da pasta `AI/`:
- `SubGameCuriosity.line` (fato reescrito no fim da rodada).
- `SubGameHintTailor.line` (dica reescrita depois de palpite errado).
- `SubGameNarrator.prefetch`.
- `SubGameNarratorFallbacks` (frases prontas por tom). Os ajustes de tom hoje não mudam nada sem IA.

Isso é relevante para a 2.6.0: as ideias 2, 6 e 8 podem usar `SubGameCuriosity` e `SubGameAIClient.validated` como base, sem escrever a infraestrutura de novo.

O `PLANO_IA_LOCAL.md` diz, na seção "Estado", que só `interpretAnswer` e `rephrase` estão ligados. O código já liga bem mais, então a seção está desatualizada.

## 2. Dados disponíveis (medidos)

| Base | Quantidade | Detalhes que importam |
|---|---|---|
| Personagens (`knowledge.json` + `character-expansion.json`) | 2.415 | 14 categorias. 2.313 têm os 10 atributos-base; 102 não |
| Atributos e perguntas | 363 atributos, 363 perguntas | Correspondência 1:1. Todo atributo tem pergunta |
| Curiosidades (`curiosidades.json`) | 275 | Todas de personagens, com fonte na Wikipédia. Maioria em Futebol (114), Artistas brasileiros (58), Cinema e TV (51). Zero de animais. 8 citam um token do próprio nome |
| Animais | 199 | Só atributos (ex.: `animal_mamifero`). Sem texto de pista e sem curiosidade. Mamíferos 110, aves 41, insetos 18 |
| Filmes (`SubGames/filmes.json`) | 150 | Pistas em emoji (3 linhas), dica em texto, ano, categoria |
| Marcas (`SubGames/logos.json`) | 100 | 4 pistas de texto por marca, 8 categorias |
| Bandeiras (`SubGames/bandeiras.json`) | 120 | 3 pistas de texto, capital, cores, continente |
| Forca (`SubGames/forca.json`) | 650 | Uma única pista por palavra, 10 categorias |
| Onde Estou? (`Geo/GeoGame.swift`) | 80 lugares | Pistas escritas à mão e `GeoFacts` (região, idioma, localização do país) |
| Impostor (`Spy/SpyGame.swift`) | 40 locais, 6 personas | Pistas sutis e óbvias por local. Falas da rodada ficam em `clues` (em memória) |

## 3. Regras que valem para as 12 ideias

1. O motor entrega o fato e o gabarito. A IA só escolhe entre opções fechadas ou redige texto a partir de fatos entregues. Nenhuma ideia deixa a IA decidir a resposta.
2. A IA não recebe o nome do item secreto. Quando precisa escrever sobre ele, recebe o fato sem o nome. A saída é conferida contra o nome e os aliases com `AITextRules.mentions`.
3. Toda saída passa pela validação que já existe: uma frase (`SubGameAIClient.isOneSentence`), sem número ou nome próprio fora das fontes (`introducesNewFact`), sem aspas e sem quebra de linha (`AITextRules.clean`). Se falhar, volta ao fallback.
4. Fallback é obrigatório e precisa ser jogável: vale para iOS 17 a 25, Apple Intelligence desligada, modo avião e o ajuste de IA desligado. Nenhuma ideia depende de IA para terminar uma partida.
5. Timeout de 4 segundos por chamada (`SubGameAIClient.timeout`). Ideia com chamadas em cadeia paga esse custo em latência.
6. A janela de contexto do modelo on-device é pequena. O número exato precisa ser confirmado na documentação da Apple antes de desenhar prompts grandes. Por isso as ideias que lidam com listas longas usam pré-seleção de poucos candidatos.
7. Antes de publicar, auditoria humana de uma amostra (sugestão: 50 saídas por modo, em aparelho real). O simulador não mostra resposta errada, conforme a regra do projeto.

Escala usada: esforço P = ajuste em código existente; M = motor novo, dados e validação; G = dados em volume ou várias chamadas com testes de regressão. Impacto 1 a 5: 5 muda o motivo de jogar, 1 é um detalhe.

## 4. Resumo

| # | Sub-jogo | Papel da IA | Esforço | Impacto | Risco principal |
|---|---|---|---|---|---|
| 1 | 20 perguntas invertido | Intérprete de pergunta livre (classificação fechada) | M | 5 | Pergunta lida no atributo errado |
| 2 | Detetive de pistas em prosa | Redatora de pistas a partir de um fato | M | 4 | Duas pistas juntas entregam o nome |
| 3 | Mímica por descrição | Ouvinte que escolhe entre 4 opções | M | 4 | IA acerta pelo que sabe do item, não pela descrição |
| 4 | Ache a mentira | Redatora da forma das 3 frases | M | 4 | "Mentira" que é verdade por falta de dado |
| 5 | Charada de personagem | Redatora de rima | M | 3 | Apelido ou fato inventado pela rima |
| 6 | Quiz de curiosidades | Redatora do enunciado | P | 4 | Só 275 itens, e 8 citam o nome |
| 7 | Advogado do diabo | Redatora de argumentos com fatos verdadeiros | M | 3 | Retórica decide, não os fatos |
| 8 | Cartão-postal | Redatora a partir de `GeoFacts` | P | 3 | Repete o conteúdo de Onde Estou? |
| 9 | Tabu com juiz | Juiz de paráfrase (sim ou não) | M | 3 | Falso positivo frustra o jogador |
| 10 | Telefone sem fio | Reescritora em cadeia | G | 3 | Derrapa para outro fato, e a latência soma |
| 11 | Revisão dos erros | Tutora que escreve o enunciado de revisão | M | 3 | Registro de erros é dado novo |
| 12 | Moderador do debate | Resumidora que cita frases literais | P | 3 | Moderador aponta o inocente por engano |

## 5. As 12 ideias

### 1. 20 perguntas invertido ("Eu penso, você pergunta")

- O app sorteia um personagem da categoria escolhida e guarda o nome em segredo.
- Você tem 20 perguntas. Pode digitar uma pergunta livre ("ele joga no Brasil?") ou tocar numa sugestão.
- No fim, escolhe o nome entre 4 opções: o certo e 3 da mesma categoria.

Papel da IA: traduzir a pergunta livre para um dos 363 atributos. O motor pré-seleciona de 5 a 15 atributos por palavra-chave e a IA devolve o índice (saída guiada, como `AIClueChoice`). O motor então lê o valor do atributo do personagem secreto. A IA não vê o nome e não responde sim ou não.

Sobre "a IA pensa": a experiência é de que a IA tem o personagem na cabeça, mas o segredo fica no motor. Só assim a resposta pode ser conferida.

Fallback sem IA: menu de 20 perguntas sugeridas, por categoria, com os mesmos atributos. Jogável do começo ao fim.

Evitar alucinação: a resposta vem de `attributes[atributo]`, nunca da IA. Se o índice não estiver na lista, o app pede para tocar numa sugestão. Se o personagem não tem o atributo, responde "Não sei sobre isso" e a pergunta não conta. Antes de responder, mostra "Entendi: 'é cantor?'" com botão de confirmar, para o jogador ver o que foi mapeado.

Dados: já existem personagens, atributos e perguntas. Faltam os termos de busca por atributo (ex.: "joga no Brasil" aponta para `brazil_team`) e a decisão sobre os 102 personagens sem os atributos-base (excluir do sorteio ou responder "não sei"). Auditoria de amostra dos atributos.

Esforço: M. Impacto: 5.

Risco: pergunta mapeada para o atributo errado ("já morreu?" lido como "vivo?") dá resposta errada e frustra. Sobreposição: `GeoInvestigation.ask` e `answer` (Onde Estou?) já responde por atributo e tem "não dá para saber". Reaproveitar o padrão, mas a diferença precisa ser clara para o jogador.

### 2. Detetive de pistas em prosa

- O app sorteia um personagem e prepara 5 pistas, da mais vaga para a mais direta.
- Cada pista vem de um fato verificado (atributo ou curiosidade), em uma frase curta.
- Você toca na resposta entre 4 opções ou digita. Cada pista extra tira 15 pontos (base 100, piso 10, como em `SubGameScoring`).

Papel da IA: redigir cada pista em uma frase a partir de um único fato. A IA não escolhe o fato, não escolhe a ordem e não vê o nome.

Fallback sem IA: a mesma pista em modelo fixo ("Nasceu antes de 1970." "Joga futebol."). Sem graça, mas roda.

Evitar alucinação: uma chamada por fato, nome bloqueado na saída, `introducesNewFact` para número e nome próprio. A ordem das pistas é do motor. Se a validação falhar, a pista usa o modelo fixo.

Dados: atributos (363) e curiosidades (275). Campo novo "revela" (1 a 3) por atributo, para ordenar. Quatro candidatos por rodada, da mesma categoria.

Esforço: M. Impacto: 4.

Risco: duas pistas juntas entregam o nome (clube e ano, por exemplo). O motor precisa checar combinações antes de sortear. Sobreposição com a investigação de Onde Estou?, que já é um caso de pistas.

### 3. Mímica por descrição

- O app mostra um item secreto (personagem, bandeira ou palavra da Forca) só para quem descreve.
- Quem descreve escreve uma frase por vez, sem nome nem aliases. Depois de cada frase, o ouvinte tenta adivinhar entre 4 opções: o certo e 3 da mesma categoria.
- Acertou na 1ª frase vale 100 pontos; na 2ª, 70; na 3ª, 40. Depois disso a rodada termina sem ponto.

Papel da IA: ouvinte. Recebe a descrição acumulada e as 4 opções e devolve o índice. Não escreve pista e não julga se a descrição é boa.

Fallback sem IA: passa o celular. Quem não descreve toca em "acertou" ou "errou", e o app anota. O jogo depende do grupo, não de um juiz automático.

Evitar alucinação: a resposta é o item sorteado do catálogo. A IA escolhe entre 4 opções fechadas. A descrição passa por `AITextRules.mentions` antes de ir ao modelo, e frase com o nome é recusada na hora. Nenhuma fala da IA muda o gabarito.

Dados: 3 ou 4 descrições por item. Bandeiras tem 3 pistas e Marcas tem 4. A Forca tem só uma pista por palavra, o que é pouco. Animais (199) não têm texto: exige escrever 2 frases por animal. Personagens também só têm atributos. Por isso o modo começa por Bandeiras e Marcas.

Esforço: M. Impacto: 4.

Risco: a IA acerta pelo conhecimento que tem do item (ela pode conhecer o personagem), e não pela descrição. Nesse caso o placar mede o modelo, não a frase. Medir com descrições de controle, sem palavras-chave.

### 4. Ache a mentira

- O app escolhe um item e mostra 3 frases sobre ele: duas são verdadeiras e uma é falsa.
- Você toca na falsa. Acertou, 100 pontos. Errou, 0, e aparece a fonte da frase verdadeira.
- A mentira altera um só fato: um ano, um clube, uma região ou um atributo.

Papel da IA: dar forma às 3 frases no mesmo estilo, a partir de fatos prontos. Dois são verdadeiros e um tem um valor trocado pelo código. A IA não escolhe a mentira e não cria fato.

Nota sobre o pedido original "invente a pista": se a IA inventasse a pista falsa sozinha, não haveria gabarito. Por isso a mentira é feita pelo código, e a IA só cuida da redação.

Fallback sem IA: as 3 frases saem de modelo fixo, com a mesma lógica. Perde o estilo, mantém o jogo.

Evitar alucinação: a mentira é criada por código, então o gabarito não depende do modelo. Antes de sortear, o motor confere a frase falsa contra os atributos do item e descarta se ela for verdadeira em outro atributo. Número ou nome fora das fontes é barrado pela validação.

Dados: atributos com clube e ano (a base de futebol tem 691 personagens com atributos de clube) e curiosidades. Lista de trocas válidas por atributo.

Esforço: M. Impacto: 4.

Risco: o valor 0 pode significar "não" ou "sem dado". Uma mentira pode ser verdade por falta de dado. Restringir a mentira a atributos completos e auditar antes.

### 5. Charada de personagem

- O app escolhe um personagem e a IA escreve uma charada de 2 a 4 linhas, em rima, sobre 3 fatos dele.
- Você digita o nome. Erro de digitação é aceito, como em Filmes, via `NearMiss`.
- Pedir mais uma linha custa 20 pontos. A última linha é a última dica.

Papel da IA: redigir a charada (rima e ritmo) a partir de 3 fatos entregues, sem nome. Não escolhe fato.

Fallback sem IA: charada em modelo fixo, sem rima ("Sou brasileiro. Nasci antes de 1970. Jogo futebol."). Pode haver um banco de charadas escritas à mão para parte dos itens.

Evitar alucinação: fatos entram validados. `introducesNewFact` barra número e nome. Apelidos e elogios ("o rei", "a maior") não vêm da IA: a validação recusa termos de elogio que não estejam nas fontes, porque rima costuma inventar apelido.

Dados: atributos e curiosidades, mais uma lista curta de apelidos verificados e uma lista de termos de elogio proibidos.

Esforço: M. Impacto: 3.

Risco: rima ruim ou ambígua, e apelido inventado. É boa para festa, mas é a ideia menos confiável deste conjunto.

### 6. Quiz de curiosidades geradas

- O app pega uma das 275 curiosidades verificadas e mostra o fato sem o nome do personagem.
- Você escolhe, entre 4 nomes da mesma categoria, quem é o personagem.
- Acertou, 100 pontos. Errou, 0, e a fonte aparece, como já acontece no resultado do modo clássico.

Papel da IA: transformar a frase do fato em enunciado de pergunta ("Qual destes artistas foi membro do Saturday Night Live?"). O nome é tirado pelo código antes de a IA ver o fato.

Fallback sem IA: o enunciado é o próprio fato, com "esta pessoa" no lugar do nome. Jogável.

Evitar alucinação: o gabarito é o id da curiosidade, escolhido pelo código. Os distratores vêm do catálogo, da mesma categoria. A saída não pode conter token do nome nem número fora do fato. Distrator que também se encaixa no fato é descartado.

Dados: `KnowledgeBase/curiosidades.json` (275), `CuriosityStore` (já usado no cartão de acerto do modo clássico), nome e aliases de cada personagem. O filtro de nome é obrigatório, porque 8 curiosidades citam um token do próprio nome. Animais não entram.

Esforço: P. `SubGameCuriosity` já existe e está sem uso, então é o caminho mais curto. Impacto: 4.

Risco: conteúdo limitado a 275 itens e só personagens. Distrator que também se encaixa no fato dá ambiguidade. Revisão humana das 275 fontes antes de publicar.

### 7. Advogado do diabo

- Dois candidatos da mesma categoria. Um é o secreto.
- Cada candidato tem um advogado de IA que lista até 3 fatos verdadeiros sobre ele, sem citar o outro.
- Você escolhe quem é o secreto. Depois, o motor mostra os fatos que os dois têm em comum e o fato que separa os dois.

Papel da IA: redigir o argumento de cada advogado, em duas frases, a partir dos fatos do próprio candidato. A IA não compara e não decide.

Fallback sem IA: argumento em modelo fixo com os mesmos fatos ("Nasceu antes de 1970. É do futebol.").

Evitar alucinação: os fatos vêm do catálogo. A comparação e o fato que separa são calculados pelo motor, então a IA não consegue mudar o gabarito. O nome do outro candidato é bloqueado na saída.

Dados: atributos. O "fato que separa" já tem padrão no motor de Onde Estou? (`answer` por atributo).

Esforço: M. Impacto: 3.

Risco: o argumento convincente ganha pelo tom, não pelos fatos. O jogador pode escolher pela retórica. Com só 2 candidatos o jogo cansa rápido.

### 8. Cartão-postal

- O app escolhe um dos 80 lugares de Onde Estou? e a IA escreve um cartão-postal de 2 a 3 linhas, como se fosse de quem está lá.
- O texto usa só os fatos do lugar: região, idioma, localização do país e as pistas escritas.
- Você escolhe o lugar entre 4 opções da mesma região.

Papel da IA: redigir o cartão a partir da lista de fatos, sem o nome do lugar, do país nem da capital.

Fallback sem IA: as pistas escritas de Onde Estou? (o modo atual).

Evitar alucinação: nome do lugar, país e idioma principal ficam numa lista de termos proibidos. A saída passa por `AITextRules.mentions` e por `introducesNewFact`. Se a validação falhar, o cartão vira a pista original.

Dados: 80 lugares, `GeoFacts` e as pistas escritas, que já existem.

Esforço: P. Impacto: 3.

Risco: é o mesmo conteúdo de Onde Estou? em outra embalagem. Se a ideia for só texto novo sobre o mesmo dado, vale como variação do modo, não como sub-jogo novo.

### 9. Tabu com juiz

- O app mostra um personagem ou filme com 3 palavras proibidas.
- Quem descreve escreve uma frase. O app confere se ela usa uma palavra proibida ou uma paráfrase dela.
- Se a frase entrega uma palavra, a rodada volta para reescrever (custa 10 pontos). Se não entregar, o outro jogador tenta adivinhar entre 4 opções.

Papel da IA: juiz de paráfrase. Para cada palavra proibida, responde se a frase a revela, com saída fechada (sim ou não). O teste exato (palavra e raiz, sem acento e sem caixa) é feito antes pelo código.

Fallback sem IA: só o teste exato. A lógica já existe em `scripts/validate_subgames.py` para a dica.

Evitar alucinação: a IA só julga a infração, não decide a resposta. A decisão do juiz vira sinal de "reescreva", nunca gabarito. Temperatura baixa e saída fechada.

Dados: 3 palavras proibidas por item, escolhidas e auditadas uma a uma (como já está previsto no item 3.2 do backlog).

Esforço: M. Impacto: 3.

Risco: falso positivo (a IA barra uma descrição boa) frustra. A saída não é totalmente determinística. Relaciona-se ao item 3.2 do backlog: se este for feito, esta vira a versão com IA.

### 10. Telefone sem fio de pistas

- O app escreve uma pista verdadeira sobre um item e passa por 3 "bots". Cada um reescreve com outras palavras.
- No fim, você escolhe o item original entre 4 opções. Acertou, 100 pontos.
- A pista original aparece no resultado, para comparar.

Papel da IA: reescrever a pista 3 vezes em cadeia, mantendo os fatos.

Fallback sem IA: a pista original aparece com as 4 opções. É um quiz comum, sem a graça de derrapar.

Evitar alucinação: em cada passo, `introducesNewFact` e uma checagem de números: se um número da pista original não estiver no passo seguinte, o passo é descartado. A derrapagem só vale para o estilo, nunca para número ou nome.

Dados: pistas de Bandeiras e Marcas, e atributos.

Esforço: G. Três chamadas em série podem somar até 12 segundos, então exige pré-geração. Impacto: 3.

Risco: a derrapagem pode levar ao item errado, e o jogador culpa o jogo. Latência alta.

### 11. Revisão dos erros

- Depois de cada partida, o app monta uma revisão de 3 perguntas com os itens em que você errou.
- Cada pergunta usa uma pista verificada do item e 4 opções do catálogo. No fim, mostra a resposta.
- O registro dos erros fica só no aparelho.

Papel da IA: tutora que escreve o enunciado da pergunta de revisão a partir da pista verificada, sem o nome. Não escolhe os itens nem as opções.

Fallback sem IA: a própria pista verificada vira o enunciado. Jogável.

Evitar alucinação: as 4 opções e a resposta vêm do catálogo. A IA não recebe o nome. `introducesNewFact` e `mentions` valem como nas demais.

Dados: registro local de itens errados por partida. É dado novo. Precisa constar no texto de privacidade e ser apagado com "Apagar tudo neste aparelho" (item 10.1 do backlog).

Esforço: M. Impacto: 3.

Risco: a revisão pode soar como castigo (ver F2.9 do backlog). E o registro de erros é um dado novo, então a política de privacidade precisa mudar.

### 12. Moderador do debate (Impostor)

- Depois da discussão do Impostor, o moderador de IA lê as falas da mesa e aponta até 2 contradições.
- Cada contradição cita uma frase literal de quem falou e faz uma pergunta a quem ouviu.
- A votação segue como hoje. O moderador não diz quem é o impostor.

Papel da IA: escolher duas falas que se contradizem e escrever a pergunta de acompanhamento, em uma frase. A IA não julga quem mente.

Fallback sem IA: a discussão atual, sem moderador. É o comportamento do jogo hoje.

Evitar alucinação: cada citação precisa ser um trecho literal da transcrição, conferido pelo código. Se não for, a contradição é descartada. O moderador recebe só as falas, não o local.

Dados: o histórico de falas já existe em memória (`SpyGame.clues` e `spokenClues`). Nada novo além do prompt.

Sobreposição: o Impostor já tem bots que falam (reações, defesas, perguntas). Esta ideia é nova só como moderador que aponta contradições.

Esforço: P. Impacto: 3.

Risco: a contradição fica óbvia para o espião e invisível para os outros, ou o contrário. A IA pode apontar um inocente por uma frase mal entendida, e o grupo culpa o jogo. Medir antes de liberar.

## 6. Recomendação para a 2.6.0

Escolha: a ideia 1 (20 perguntas invertido) e a ideia 6 (Quiz de curiosidades).

Por que estas duas:
- Ideia 1: maior impacto (5). Usa o catálogo mais rico, com 2.415 personagens e 363 atributos. A IA faz a tarefa mais fácil de validar, que é classificar num conjunto fechado, e o motor já tem o padrão de pergunta por atributo (Onde Estou?).
- Ideia 6: o menor esforço (P). `SubGameCuriosity` e `SubGameAIClient.validated` já existem e estão sem uso. Os 275 fatos já têm fonte. Serve para validar o padrão "IA redige, código decide" antes da ideia 1.

Por que não as outras agora: a 2 e a 4 entregam o nome ou criam mentira verdadeira; a 3 exige texto para 199 animais; a 10 e a 12 custam mais ou têm risco alto de frustração.

Roteiro de implementação (ordem sugerida: primeiro a 6, depois a 1):

1. Fechar a base. Compilar o código de IA no Xcode 26 (SDK iOS 26) e no deployment target iOS 17, como já está no `PLANO_IA_LOCAL.md`. Confirmar o limite de contexto do modelo. Atualizar a seção "Estado" do plano. Pronto quando: o build passa nos dois alvos e a decisão sobre `SubGameCuriosity` (ligar ou remover) está tomada.

2. Dados da ideia 6. Gerar `quiz-curiosidades.json` a partir de `curiosidades.json` por script ao lado de `validate_subgames.py`. O script falha se o enunciado tiver token do nome, se o distrator compartilhar atributo que faça o enunciado servir a dois nomes, ou se faltar fonte. Auditoria humana das 275 fontes antes de publicar. Pronto quando: o script passa e a revisão está marcada no CSV de revisão.

3. Motor da ideia 6 em Swift, sem interface. Sorteio com semente, distratores da mesma categoria, pontuação por `SubGameScoring`. Testes XCTest com semente fixa, sem IA. Pronto quando: os 275 itens geram 4 opções únicas e nenhum enunciado vaza o nome.

4. IA da ideia 6. Chamar `SubGameCuriosity` com o nome já removido. Sem IA, o enunciado é o fato com "esta pessoa". Registrar a taxa de nil por motivo (timeout, validação). Pronto quando: 50 saídas no aparelho real foram auditadas e a taxa de fallback foi anotada.

5. Dados da ideia 1. Montar a lista de busca dos 363 atributos (palavras-chave e sinônimos). Decidir o tratamento dos 102 personagens incompletos. Auditar uma amostra de personagens contra a fonte. Combinar o limite de erro antes da auditoria (sugestão: nenhum erro nos 10 atributos-base em 50 personagens sorteados). Pronto quando: a auditoria atinge o limite combinado.

6. Motor da ideia 1. `TwentyQuestionsEngine`: segredo, orçamento de 20 perguntas, resposta pelo atributo, "não sei", 4 opções no palpite. Funções puras e testáveis. Simular com semente: mil partidas sem erro de regra (nunca mais de 20 perguntas, nenhum nome vazado). Medir também a vitória e o número médio de perguntas no menu, que é a referência.

7. Mapeamento da pergunta livre. Pré-seleção de 5 a 15 atributos por palavra-chave e a IA devolve o índice (saída guiada, como `AIClueChoice`). Mostrar "Entendi: ..." antes de responder. Sem IA, o menu. Pronto quando: um conjunto de 100 perguntas escritas à mão, com o atributo esperado, tem a taxa de acerto de mapeamento medida e comparada com o limite combinado.

8. Interface das duas. Telas no padrão de `SubGame` (`SubGameCore`, `SubGameBottomBar`, `SubGameResultView`). Identificadores `twenty-*` e `curiosity-*` para o teste de interface, como em Filmes. VoiceOver e Dynamic Type no tamanho máximo. Pronto quando: a partida completa roda no iPhone com IA ligada, com IA desligada e em modo avião.

9. Loja e privacidade. Nenhum dado novo sai do aparelho. O texto da loja diz "IA no aparelho, quando disponível" e não promete nada que não foi testado. Pronto quando: o texto foi revisado contra o checklist de loja.

10. Antes do envio. Auditoria humana de 50 saídas por modo em aparelho real. Teste com Apple Intelligence desligada. Confirmar que a versão sem IA é idêntica ao fallback. Pronto quando: a auditoria está registrada.

O que fica para depois da 2.6.0: as ideias 2 e 4 (exigem a validação de mentira e de pistas combinadas), a 3 (exige texto para animais) e as demais.
