# Ideias para a 2.5.0: frente 1 (conteúdo e catálogo) e frente 2 (motor de perguntas e IA on-device)

Data: 2026-12-25. Branch `release/2.4.0`, pasta `quem-sou-eu-apoio`. Este arquivo não foi commitado.

Fontes lidas: `docs/roadmap-2.4.0/` (LOJA.md e demais notas), `docs/roadmap-2.3.0/PLANO_2.3.0.md`, `docs/content/ROADMAP-1000.md`, `docs/content/BENCHMARK-1.4.1-motor.md`, `iosApp/Sources` (AI, GameEngine, SubGame, Flags, Hangman, Spy, Geo, Progress2, Data, Product) e os JSON de `iosApp/Resources`.

Legenda:
- Esforço: P = um ajuste ou uma tela; M = uma função ou um lote de conteúdo com teste; G = mudança no motor, tela nova ou depende de revisão externa.
- Impacto: de 1 (baixo) a 5 (alto).
- Risco: o que pode dar errado.

Nenhuma ideia repete o que o app já tem. Quando uma ideia toca um item do backlog da 2.3.0, a relação aparece no texto.

## Achados que sustentam as ideias

- **Atenção, texto de loja:** `docs/roadmap-2.4.0/LOJA.md` (linhas 34 e 72) e `store-kit/RELEASE_2.4.0.md` dizem que, sem IA, o jogo usa frases prontas. No código, o narrador de Bandeiras sem IA mostra só o texto canônico (`narratorLine = canonical` em `FlagsGameView.swift`). As frases por tom de `SubGameNarratorFallbacks` só são chamadas em testes. Por isso o item 32 da 2.3.0 ("Feito") não bate com o código.
- O tom (Calmo, Zoeiro, Sério) só muda a fala da IA, e só em Bandeiras. A 2.3.0 diz que o tom vale também para a Forca, mas a Forca não chama o narrador.
- Banco: 2.415 pessoas e 363 perguntas. Cada valor é 0, 1 ou 0,5 (desconhecido). Há 545 valores 0,5, 110 deles só em `artist`.
- Perguntas que medem a mesma coisa: 17 "Nasceu antes de X?" (de 1800 a 2000) e 55 de clube (`club_*`). O motor soma cada uma como evidência independente.
- Quase-gêmeos: 78 pares no Futebol e 70 em Cinema e TV diferem em uma só pergunta. Em Animais, "Hipopótamo" e "Hipopótamo-comum" diferem em um atributo.
- Motor (benchmark 1.4.1): no modo Todos, o primeiro palpite ideal é 78,9%, o acerto final com 10% de erros fica perto de 67% e são 14,7 perguntas no cenário ideal.
- Forca: as 650 palavras têm uma pista cada. Bandeiras: os 120 países têm três pistas cada.
- Curiosidades: 275 fatos, todos de personagens (cerca de 11% do banco). Filmes (150) e Logos (100) têm dados e entram em conquistas e ranking, mas não têm tela de jogo.
- Fotos: 43 de 2.415 personagens têm imagem. Os demais usam ícone ou emoji.
- Filtro de spoiler: `AITextRules.mentions` compara por substring. Um termo proibido como "mar" bloqueia também "marca" e "mariposa", e a IA cai na frase de reserva.
- Código sem chamada no app: `SubGameHintTailor`, `SubGameCuriosity` e `SubGameNarrator.prefetch`.

## Frente 1: conteúdo e catálogo

### F1.1 Revisar os 545 valores incertos (0,5)
Os valores 0,5 são "não sei" gravados como dado. Auditar os 545, começando por `artist` (110), e trocar cada um por 0 ou 1 com fonte, ou tirar a pergunta da pessoa.
- Esforço: M · Impacto: 4 · Risco: exige revisão humana; sem fonte, o valor neutro continua sendo o padrão.

### F1.2 Teste de quase-gêmeos no CI
Um script lista pares da mesma categoria que diferem em uma só pergunta (hoje 78 no Futebol e 70 em Cinema e TV) e gera aviso no CI, sem bloquear.
- Esforço: P · Impacto: 3 · Risco: pares reais, como Rodrygo e Vinícius Júnior, são legítimos; por isso aviso e não erro.

### F1.3 Resolver o par Hipopótamo e Hipopótamo-comum
Os dois têm os mesmos atributos, com uma diferença, e na prática são o mesmo animal. Decidir se um dos dois sai ou se as espécies são separadas por um atributo de habitat ou tamanho.
- Esforço: P · Impacto: 3 · Risco: remover item muda o portão de jogo; rodar o simulador antes de publicar.

### F1.4 Data de verificação em fatos que mudam
Cada personagem ganha a data da última checagem de fatos que mudam: vivo ou morto, clube, cargo e status de ameaça. O histórico já tem dois casos (Warren Buffett e Clint Eastwood).
- Esforço: M · Impacto: 5 · Risco: a checagem depende de fonte atual; sem ela, vira só uma lista para revisão.

### F1.5 Pacote de bandeiras dos estados brasileiros
As 27 unidades da federação como pacote de "Qual bandeira?", no mesmo formato das 120 atuais, com pistas e três níveis.
- Esforço: M · Impacto: 4 · Risco: desenhos e cores oficiais precisam de conferência; confirmar a origem de cada arte.

### F1.6 Segunda pista para as palavras da Forca
As 650 palavras têm uma pista só. Escrever uma segunda (e uma terceira no nível 3) para a compra de dica. A regra de CI que já proíbe trecho de 5 letras da palavra vale para as pistas novas.
- Esforço: M · Impacto: 4 · Risco: pista que entrega a palavra por sinônimo; a regra de CI cobre trecho exato, não sinônimo.

### F1.7 Ampliar a Oceania nas bandeiras
A Oceania tem 9 das 120 bandeiras. Com tão poucas, quase não há país do mesmo continente para servir de distrator. Completar com países e territórios reconhecidos, com pistas.
- Esforço: M · Impacto: 2 · Risco: territórios não soberanos exigem um critério de inclusão escrito antes.

### F1.8 Palavras sazonais na Forca
Quarenta palavras de Carnaval, Festa Junina e Natal, as temporadas que já existem em `ProgressRules`. Ganham destaque no mês e continuam no banco normal nos outros meses.
- Esforço: M · Impacto: 3 · Risco: o efeito some se a temporada não aparecer na tela inicial.

### F1.9 Pacote Lusófonos
Hoje há 40 pessoas de Portugal, 1 de Cabo Verde, 1 da Guiné-Bissau e nenhuma de Angola, Moçambique, São Tomé ou Timor-Leste no campo de país. Um pacote para Personalidades, Música e Futebol, com pelo menos 20 pessoas.
- Esforço: G · Impacto: 3 · Risco: as fontes precisam estar em português de cada país; sem revisão, o viés vai para o jogo.

### F1.10 Perguntas novas para as categorias mais finas
Tecnologia e negócios tem 30 perguntas para 61 pessoas, Moda e reality tem 29 para 58, e Criadores digitais tem 37 para 58. Completar com perguntas de papel e de estilo, como "faz vilão?" para atores.
- Esforço: G · Impacto: 4 · Risco: pergunta nova muda o motor; passa pelo portão de jogo antes de subir.

### F1.11 Curiosidade para bandeiras e palavras da Forca
As 275 curiosidades atuais são só de personagens. Um fato curto e com fonte por bandeira e, aos poucos, por palavra da Forca, mostrado ao fim da rodada.
- Esforço: G · Impacto: 3 · Risco: são 120 fatos para checar, e um erro sobre um país aparece na tela sem contexto.

### F1.12 Modo Filmes com os dados que já existem
`filmes.json` tem 150 títulos e já alimenta conquistas e ranking, mas não tem tela. Um "Qual é o filme?" no formato da Forca, com pistas de ano, gênero e personagem principal, em texto e sem pôster.
- Esforço: G · Impacto: 4 · Risco: tela nova; a ficha da loja precisaria mudar; títulos têm direitos, então o texto deve ser só o que é público.

### F1.13 Locais do Impostor por época
Locais de festa junina, Carnaval, Copa e Natal, somados aos atuais e liberados na temporada.
- Esforço: P · Impacto: 3 · Risco: um local sazonal pode ser ambíguo e confundir a dedução.

### F1.14 Pacote "Para a família" com revisão de classificação
Um subconjunto de personagens e perguntas sem temas adultos (política partidária, mortes, crimes), revisado por inteiro, como pacote infantil. Relaciona-se ao item 29 da 2.3.0, mas cria um pacote, não um nível de dificuldade.
- Esforço: G · Impacto: 3 · Risco: muda a classificação indicativa e o texto da loja; a revisão precisa cobrir o pacote todo.

### F1.15 Pacotes por década de fama
"Anos 80 e 90" e "Anos 2000 e 2010", com um atributo novo de época de fama por personagem, usando as perguntas de nascimento como base.
- Esforço: G · Impacto: 3 · Risco: época de fama é subjetiva; sem fonte, o atributo vira opinião.

### F1.16 Lote trimestral de personagens em alta
A cada versão, de 15 a 20 personagens novos e em alta, com fonte e data de verificação. O volume de 1.000 já foi atingido, então o foco é frescor.
- Esforço: M · Impacto: 4 · Risco: cada lote precisa das checagens de `docs/content/ROADMAP-1000.md` (T1 a T13), o que pesa no fluxo.

### F1.17 Triagem dos relatos de resposta errada
O app já grava os relatos e os exporta (`AnswerReportStore`). Falta um script que lê o arquivo exportado e aponta o personagem e a pergunta envolvida, para decidir a correção.
- Esforço: P · Impacto: 4 · Risco: relatos vêm só de quem usa o app, sem canal de resposta; a triagem continua manual.

### F1.18 Personagens que o simulador demora a adivinhar
Lista dos 30 personagens que levam mais perguntas no simulador (no cenário ideal e com erros), para revisar os atributos deles antes de criar mais conteúdo.
- Esforço: P · Impacto: 4 · Risco: se o simulador não registra as perguntas por personagem, a primeira tarefa é esse registro.

### F1.19 Onde Estou? por região brasileira
Um caso por região (Norte, Nordeste, Centro-Oeste, Sudeste e Sul), com pistas e créditos de foto no mesmo padrão de `GeoPhotoCreditsView`.
- Esforço: G · Impacto: 3 · Risco: cada foto precisa de licença e crédito; sem licença clara, a foto não entra.

### F1.20 Revisar as 64 perguntas quase unânimes
No modo Todos, 64 perguntas têm menos de 3% ou mais de 97% de "sim". Elas quase não separam candidatos. Revisar se ainda servem a algum grupo ou tirá-las do modo Todos.
- Esforço: M · Impacto: 2 · Risco: tirar pergunta muda o motor; rodar o portão antes.

## Frente 2: motor de perguntas e IA on-device

### F2.1 Reconfirmar a resposta decisiva
Quando o líder já teve uma rejeição e a diferença para o segundo está abaixo de um limiar, o motor volta a perguntar a pergunta que mais separa os dois primeiros. Mira o modo Todos, que acerta cerca de 67% com 10% de erros.
- Esforço: M · Impacto: 5 · Risco: aumenta as perguntas por partida; o portão de jogo e a simulação com erros dizem se vale a pena.

### F2.2 Famílias de perguntas com peso dividido
Agrupar perguntas que medem a mesma coisa (17 "Nasceu antes de", 55 de clube) e dividir o peso da família, para que uma idade não conte 17 vezes. Hoje cada pergunta conta como evidência independente.
- Esforço: G · Impacto: 5 · Risco: muda a verossimilhança de todo o motor; exige o portão completo (sementes 42 a 47) e não pode regredir no modo Todos.

### F2.3 Pular pergunta redundante
Antes de perguntar, o motor compara a divisão de candidatos que a pergunta causaria com a das perguntas já feitas. Se for quase igual, pula. Evita sequências como "Nasceu antes de 1993?" seguida de "Nasceu antes de 1994?".
- Esforço: P · Impacto: 3 · Risco: pode pular a única pergunta que desempataria; a regra precisa de uma diferença mínima entre divisões.

### F2.4 Desempate direto entre os dois líderes
Quando os dois primeiros estão próximos, o motor pergunta o que mais separa esses dois, e não o que mais reduz a entropia de todos os candidatos.
- Esforço: P · Impacto: 4 · Risco: pode aumentar as perguntas no caso médio; testar no simulador com o mesmo protocolo.

### F2.5 Três opções na zona de incerteza
Com confiança entre 0,35 e 0,60 (os limiares já existem em `GuessPolicy`), em vez de palpitar um nome, o app mostra os três primeiros e o jogador escolhe. Reduz perguntas sem exigir confiança alta.
- Esforço: M · Impacto: 4 · Risco: o palpite vira múltipla escolha e perde desafio; no modo Todos, pode aparecer um nome que o jogador não conhece.

### F2.6 Limiar de palpite por categoria
Hoje 0,60 vale para todas as categorias. Calibrar por categoria no simulador, porque Moda (58 pessoas) e Futebol (691) têm perfis de erro bem diferentes.
- Esforço: M · Impacto: 3 · Risco: a calibração no simulador pode não refletir o jogador real e ajustar demais as sementes do portão.

### F2.7 Editar qualquer resposta anterior
Hoje só a última resposta pode ser desfeita. O motor já reconstrói o estado a partir da lista (`replaying`), então dá para trocar qualquer resposta e refazer as seguintes.
- Esforço: M · Impacto: 4 · Risco: perguntas seguintes podem mudar ao editar, o que confunde; mostrar a mudança antes de confirmar.

### F2.8 Peso de popularidade no primeiro palpite
Um campo de popularidade por personagem, de fonte pública (por exemplo, visitas à Wikipédia), define a ordem dos palpites. Um controle "Famosos ou qualquer um" no início da partida decide o peso.
- Esforço: G · Impacto: 4 · Risco: dado novo, com viés cultural e risco de ficar desatualizado; muda o primeiro palpite de forma grande, então exige portão e teste de regressão.

### F2.9 Por que o palpite errou
Ao perder, o app mostra as respostas que mais empurraram o palpite errado, pelo replay do motor. Explica a derrota e alimenta a leitura dos erros.
- Esforço: M · Impacto: 3 · Risco: o texto pode soar como culpa do jogador; redigir com cuidado e mostrar só depois do fim da partida.

### F2.10 Pista de atributo ao travar
Um botão "me dá uma pista" mostra a resposta de uma pergunta ainda não feita, escolhida pelo motor para cortar muitos candidatos. Custa uma pergunta do limite e vale uma vez por partida.
- Esforço: M · Impacto: 3 · Risco: entrega um fato do personagem; no modo Todos, a dedução pode ficar óbvia.

### F2.11 Curiosidade como pista paga
Usar as 275 curiosidades verificadas como pista durante a partida, com o nome e as palavras do personagem barrados pelo filtro de spoiler. Só vale para personagens que têm curiosidade. Parecido com o item 20 da 2.3.0, mas como pista paga no meio da partida.
- Esforço: P · Impacto: 3 · Risco: a curiosidade pode citar o personagem de forma indireta (um filme, um clube), e o filtro não pega referência.

### F2.12 Forca: dica grátis no quarto erro
Ao chegar ao quarto erro, a dica da palavra (hoje paga, 20 pontos) passa a ser grátis, uma vez por palavra. Reduz a frustração do fim da partida.
- Esforço: P · Impacto: 3 · Risco: deixa a Forca mais fácil e reduz o peso da pontuação; medir com as estatísticas locais em testes antes de liberar.

### F2.13 Narrador conforme a confiança do motor
Frase de tensão ligada ao estado do motor: "Estou quase lá" quando sobram poucos candidatos, "Ainda tem muita gente na disputa" quando sobram muitos. Sem nomes e sem categoria exata. Reserva em modelo fixo, IA opcional.
- Esforço: P · Impacto: 3 · Risco: confiança mal calibrada gera frase enganosa; validar com o simulador antes de ligar.

### F2.14 Narrador que lembra a última resposta firme
Frase de transição que cita a última resposta firme, como "Você disse que não é do futebol, então vamos por outro caminho". Montada por modelo fixo, sem IA, só para respostas "Sim" ou "Não".
- Esforço: P · Impacto: 3 · Risco: lembrar uma resposta que depois foi desfeita; por isso só respostas firmes e sem desfazer.

### F2.15 Ligar as frases prontas por tom sem IA
Chamar `SubGameNarratorFallbacks` quando a IA estiver desligada ou indisponível, para que o tom escolhido nos Ajustes faça efeito sem IA. Ao mesmo tempo, decidir sobre `SubGameHintTailor`, `SubGameCuriosity` e `SubGameNarrator.prefetch`, que não têm chamada. Fecha a divergência com o texto da loja (ver Achados).
- Esforço: P · Impacto: 4 · Risco: se a loja continuar dizendo "frases prontas", o texto só fica verdadeiro depois desta ideia; testar o modo avião e o modo sem IA nos Ajustes.

### F2.16 Narrador na Forca e nos eventos de início, vitória e derrota
Hoje só Bandeiras narra, e só em acerto e erro. Ligar o narrador à Forca e aos eventos de início, vitória e derrota, que já estão escritos em `SubGameNarratorFallbacks`. Relaciona-se aos itens 18 e 28 da 2.3.0.
- Esforço: P · Impacto: 3 · Risco: a frase de vitória pode aparecer junto com a tela de resultado; conferir a sobreposição em `SubGameResultView`.

### F2.17 Locutor de estádio como quarto tom
Um tom "Locutor" para Futebol e Outros esportes, com falas de reserva para os cinco eventos, como o tom Zoeiro já tem.
- Esforço: M · Impacto: 2 · Risco: cada tom novo precisa de quatro falas de reserva por evento, revisadas; sem isso, o texto de reserva soa pior.

### F2.18 Filtro de spoiler por palavra inteira
`AITextRules.mentions` compara por substring: um termo proibido como "mar" também bloqueia "marca" e "mariposa", e a IA cai na frase de reserva. Trocar por comparação de palavra inteira, com radical e plural, e manter os testes de vazamento.
- Esforço: P · Impacto: 3 · Risco: plural e radical mal feitos deixam vazar o nome; testar com nomes reais do banco.

### F2.19 Nível que responde ao jogador (Bandeiras)
Dentro da partida, o nível sobe após três acertos seguidos e desce após dois erros, com a mesma pontuação máxima por rodada. Hoje o nível depende só do número da rodada (1 a 3, 4 a 7 e 8 a 10). Não usa histórico; só o que acontece na partida.
- Esforço: P · Impacto: 3 · Risco: a dificuldade pode ficar irregular; mostrar o nível da rodada na tela para o jogador entender a mudança.

### F2.20 Orçamento de perguntas escolhido pelo jogador
Três opções na tela inicial: Rápido (8 perguntas), Padrão (14) e Paciente (até 30). O teto já existe em `GuessPolicy`; o que muda é o limite escolhido e um aviso de precisão menor no modo Rápido.
- Esforço: P · Impacto: 3 · Risco: no modo Rápido a precisão cai; o aviso precisa ser honesto e medido antes no simulador.
