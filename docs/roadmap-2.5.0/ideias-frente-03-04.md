# Ideias para a 2.5.0: frentes 3 e 4

Status: 2026-12-25, branch `release/2.4.0` (worktree `quem-sou-eu-apoio`, commit d9c802b). Lista de ideias, não é plano aprovado. Nada foi implementado e este arquivo não foi commitado.

Frentes:
- **Frente 3**: novos sub-jogos e modos (ideias 3.1 a 3.20).
- **Frente 4**: retenção e progressão (ideias 4.1 a 4.20).

Legenda:
- **Esforço**: P (até 2 dias), M (de 3 a 7 dias), G (mais de uma semana).
- **Impacto**: 1 (baixo) a 5 (alto), para o jogo e para a retenção.
- **Risco**: o que pode dar errado, incluindo dependências e exigências de conteúdo ou de loja.

Regra que vale para todas as ideias: nada sai do aparelho, sem conta e sem coleta. Ideia que mexe em texto de quiz, dica, pista ou curiosidade só entra depois de auditoria humana (ver a memória do projeto sobre simulador e resposta errada).

## Achados verificados no código

Não são ideias. Aparecem aqui porque mudam o ponto de partida da frente 4.

1. **Só Bandeiras e Forca alimentam o progresso.** `ProgressHub.shared.record` é chamado apenas em `Flags/FlagsGameView.swift` (linhas 522 e 543) e em `Hangman/HangmanGameView.swift` (linhas 389, 397 e 411). Clássico, Quem é o Impostor?, Onde Estou? e Detetive não geram XP, sequência de dias, missões nem conquistas. As conquistas por partida e por temporada ficam paradas nesses modos.
2. **Filmes e Marcas não têm tela.** Existem em `SubGameKind`, nos dados (`SubGames/filmes.json` com 150 itens e `logos.json` com 100) e nos textos de progresso, mas nenhum jogo os oferece. Consequências em `Progress2/ProgressCatalog.swift`:
   - 6 das 30 conquistas não podem ser desbloqueadas: `todos-os-jogos`, `diaria-todos`, `filmes-10`, `filmes-100`, `marcas-10` e `marcas-100`.
   - As missões `movies-8` e `brands-8` entram em 4 das 6 janelas semanais de `ProgressRules.weeklyMissionDefinitions`. Nessas semanas, uma das três missões é impossível.
3. **Forca em grupo não existe no código.** A ficha da 2.2.0 diz "passa o celular para o grupo" (`docs/roadmap-2.4.0/LOJA.md`, seção 8, item 1). A ideia 3.8 trata disso.

Correção sugerida antes de qualquer ideia da frente 4: tirar as conquistas e missões impossíveis ou ligar Filmes e Marcas a uma tela.

---

## Frente 3: novos sub-jogos e modos

### 3.1 Mímica em equipes
- Descrição: um jogador recebe uma personalidade escondida (com a mesma tela "Entregue o celular" do Impostor) e tem 60 segundos para mimar. A equipe adivinha em voz alta e quem mima marca o acerto. Usa as categorias do Clássico.
- Esforço: M · Impacto: 4
- Risco: a carta aparece se o celular ficar visível durante a mímica. Nomes de espécies em Animais são difíceis de mimar; vale filtrar por categoria.

### 3.2 Tabu
- Descrição: o jogador descreve a personalidade sem usar 3 palavras proibidas. As proibidas saem das pistas do próprio item, e o validador `validate_subgames.py` já barra palavra da resposta na dica.
- Esforço: M · Impacto: 4
- Risco: a pista pode citar o nome com outra grafia ou em parte. As proibidas precisam de auditoria humana item a item.

### 3.3 Relâmpago de 60 segundos
- Descrição: quiz de 4 alternativas com bandeiras, contra o relógio. Acerto soma, erro desconta 5 segundos. Ao zerar o tempo, a pontuação vai para o Recordes.
- Esforço: P · Impacto: 4
- Risco: pressão de tempo afasta quem usa VoiceOver ou Reduzir Movimento. Precisa de tempo estendido nos Ajustes e de anúncio do tempo restante.

### 3.4 Mix Expresso
- Descrição: uma partida de 10 rodadas sorteadas entre Bandeiras e Forca, com placar único. Cada rodada usa `SubGameScoring.roundScore`, com piso de 10 pontos.
- Esforço: M · Impacto: 4
- Risco: os motores têm regras diferentes (dica da Forca cobra pontos, Bandeiras tem penalidade por erro). Exige teste de regressão do placar combinado.

### 3.5 Mapa do Brasil por estado
- Descrição: o jogador toca no estado certo no mapa (27 unidades). Três tentativas por rodada, com dica de região paga em pontos. Para VoiceOver, uma lista alternativa com os 27 estados.
- Esforço: G · Impacto: 4
- Risco: precisa de malha geográfica com licença clara (IBGE) e de zoom, porque Sergipe e o Distrito Federal são menores que 44 pt. O mapa de bandeiras da aba Progresso não serve de base.

### 3.6 Trilha de viagem
- Descrição: tabuleiro de 24 casas. Cada casa dispara uma rodada de Bandeiras ou Forca, e quem chega primeiro ao fim vence. O dado é tocado na tela.
- Esforço: G · Impacto: 3
- Risco: escopo grande. O balanceamento das casas não é coberto por `scripts/simulate_motor.py`, que simula só o motor de perguntas.

### 3.7 Duelo em rede local
- Descrição: dois aparelhos na mesma rede Wi-Fi ou por Bluetooth jogam a mesma rodada de Bandeiras ao mesmo tempo. Sem internet e sem servidor (MultipeerConnectivity).
- Esforço: G · Impacto: 3
- Risco: pede permissão de rede local. Exige dois aparelhos para teste, que o CI não cobre. A frase "nada sai do aparelho" da loja precisaria ser revista.

### 3.8 Forca em grupo (passa o celular)
- Descrição: implementar o modo que a ficha da 2.2.0 já anuncia. Um jogador escolhe a palavra e os outros tentam letra por letra, com placar por rodada. Pode reaproveitar o lobby e a tela de passar o celular do Impostor.
- Esforço: M · Impacto: 4
- Risco: sem isso, a frase da ficha 2.2.0 fica sem lastro. Escolher a palavra à vista dos outros pode revelá-la; precisa de tela de ocultação.

### 3.9 Caça-palavras com a Forca
- Descrição: grade de 10 por 10 com 6 palavras da Forca da categoria escolhida. O jogador arrasta sobre as letras para marcar cada palavra.
- Esforço: M · Impacto: 3
- Risco: arrastar em tela pequena exige alvo grande. Palavras com espaço ou hífen precisam de filtro. Falta uma forma clara de usar a tela com VoiceOver.

### 3.10 Mini-cruzadinha 5 por 5
- Descrição: uma cruzadinha por dia, montada com palavras da Forca de até 5 letras. As pistas (campo `hint`) viram as definições. Aparece ao lado da Palavra do dia.
- Esforço: G · Impacto: 4
- Risco: o gerador de grade precisa de testes. A pista da Forca pode entregar a palavra, por isso as definições precisam de nova curadoria. Conferir antes quantas palavras de 5 letras o banco de 650 tem.

### 3.11 Qual não pertence?
- Descrição: quatro itens da mesma categoria e um intruso de outra. O jogador toca no intruso e a tela mostra por quê. Usa as categorias já curadas dos itens.
- Esforço: P · Impacto: 3
- Risco: intruso ambíguo gera reclamação (por exemplo, dois animais da mesma família). Cada conjunto precisa de revisão humana.

### 3.12 Viagem no tempo (filmes por década)
- Descrição: rodadas de filmes filtradas por década (anos 80, 90, 2000). O ano usa o campo `extras.ano`, que existe nos 150 filmes, e só aparece na resposta.
- Esforço: M · Impacto: 3
- Risco: o modo Filmes ainda não tem tela, então o esforço inclui a tela inteira. Algumas décadas podem ter poucos títulos. Ano de lançamento pode diferir do ano no Brasil.

### 3.13 Ordem certa
- Descrição: o jogador ordena 4 países por área ou população e, no fim, vê o valor real de cada um com a data de referência.
- Esforço: M · Impacto: 3
- Risco: o banco não tem campo numérico (`GeoFacts` só traz região, idioma e localização). População muda todo ano, então sem data de referência o jogo fica errado. Exige fonte para cada número.

### 3.14 Revelação em pixel
- Descrição: a imagem começa com blocos grandes e fica nítida a cada 3 segundos. Quem adivinha antes ganha mais. Usa as 43 imagens de `Resources/Characters`.
- Esforço: M · Impacto: 3
- Risco: parte das imagens são fotos de pessoas, com crédito e licença a conferir. A tela de créditos hoje cobre só as fotos do Onde Estou?.

### 3.15 Bingo de bandeiras
- Descrição: cada jogador tem uma cartela de 3 por 3 com 9 bandeiras. O app sorteia uma bandeira por vez de um conjunto de 120, e as cartelas são marcadas. Vence quem completa uma linha e confirma.
- Esforço: M · Impacto: 3
- Risco: uma partida pode durar até 120 sorteios. Cartelas precisam ser únicas, e a confirmação precisa de regra para evitar trapaça na mesma mesa.

### 3.16 Torneio mata-mata
- Descrição: chave de 4 ou 8 jogadores para passar o celular, com rodada única de Bandeiras ou Impostor. O vencedor de cada confronto avança e o campeão aparece no fim.
- Esforço: M · Impacto: 3
- Risco: chave de 8 cabe mal em tela pequena. Se um jogador desistir no meio, a chave trava e precisa de regra de desistência.

### 3.17 Modo Aula
- Descrição: o professor monta uma lista de 10 itens de Geografia (bandeiras), História ou Ciências (animais). A turma joga por rodadas e ao final vê o placar e a revisão dos erros. Sem conta e sem coleta.
- Esforço: M · Impacto: 3
- Risco: uso com crianças pede classificação indicativa e revisão do conteúdo de História e Ciências. Não deve entrar na ficha da loja sem essa revisão.

### 3.18 Roleta da festa
- Descrição: um botão sorteia o próximo modo e uma regra extra para a rodada, como pontos em dobro, sem dica ou troca de quem responde. Pensado para o celular na mesa.
- Esforço: P · Impacto: 3
- Risco: regras demais confundem, então o limite deve ser de 3. Pontos em dobro não podem valer para o Recordes, senão o ranking perde o sentido.

### 3.19 Uma chance
- Descrição: modo de uma tentativa por rodada, sem dica e sem pular. Partida curta, de 5 rodadas, com pontuação própria.
- Esforço: P · Impacto: 3
- Risco: frustração. A Forca foi desenhada com várias tentativas, então o modo deve ser opcional e curto.

### 3.20 Anagrama da Forca
- Descrição: as letras de uma palavra da Forca aparecem embaralhadas e o jogador digita a palavra. Usa o campo `normalized` e aceita grafia com erro leve pelo `NearMiss`.
- Esforço: P · Impacto: 3
- Risco: alguns anagramas formam outra palavra válida, e o banco precisa de checagem. Expressões com espaço são difíceis de embaralhar bem.

---

## Frente 4: retenção e progressão

### 4.1 Metas escolhidas pelo jogador
- Descrição: além das 3 missões automáticas da semana, o jogador escolhe até 2 metas num menu curto (por exemplo, "acertar 15 sem dica"). Cada meta concluída vale 20 XP.
- Esforço: M · Impacto: 3
- Risco: metas fáceis demais inflam o nível. O XP extra precisa de teto semanal.

### 4.2 Trilha do mês
- Descrição: um caminho de 30 casas no mês, com um marco a cada 5 dias jogados. Os dias não precisam ser seguidos. Cada marco mostra um resumo do mês (partidas, acertos e melhor jogo).
- Esforço: M · Impacto: 3
- Risco: repete o papel da sequência de dias e das missões. Se a trilha zerar todo mês, quem falhou sente perda. Precisa mostrar o que acrescenta.

### 4.3 Cofre de dicas
- Descrição: a cada 5 acertos, o jogador ganha 1 dica grátis para Bandeiras ou Forca, sem custo em pontos. O cofre guarda no máximo 3 dicas.
- Esforço: M · Impacto: 4
- Risco: mexe no equilíbrio das dicas pagas (`revealCost` da Forca e penalidade de Bandeiras) e na pontuação. Pode inflar o Recordes. Simular antes de liberar.

### 4.4 Maestria por categoria
- Descrição: cada categoria do Clássico ganha três níveis (bronze, prata e ouro) conforme a fração de personalidades descobertas. A tela de categorias já mostra "descobertas", então só acrescenta os níveis.
- Esforço: P · Impacto: 3
- Risco: categorias grandes, como Futebol, ficam longe do ouro. Os níveis devem usar fração e não número absoluto.

### 4.5 Passaporte de categorias
- Descrição: um carimbo na primeira partida de cada uma das 14 categorias. Ao completar as 14, um selo do passaporte aparece na aba Coleção.
- Esforço: P · Impacto: 3
- Risco: o passaporte acrescenta pouco se o selo for só um número. Não deve competir com a conquista "Curioso de todos os jogos", que já está quebrada (achado 2).

### 4.6 Revisão do dia na Início
- Descrição: um cartão na Início mostra 3 erros antigos de Bandeiras ou Forca, com o botão "Revisar agora". Some quando as 3 forem revisadas ou quando o jogador tocar em "Hoje não".
- Esforço: P · Impacto: 4
- Risco: lembrar o erro pode frustrar. Precisa do "Hoje não" e de tom Calmo. Só deve entrar depois que a aba Revisão estiver validada no iPhone.

### 4.7 Quanto falta
- Descrição: no fim de cada partida, uma linha diz o que falta para a próxima meta, por exemplo "Faltam 2 acertos para a missão de bandeiras". Não aparece quando a meta é impossível.
- Esforço: P · Impacto: 4
- Risco: texto repetido vira ruído. Sem corrigir as missões impossíveis (achado 2), a linha mente em 4 das 6 semanas.

### 4.8 Lembrete de jogo esquecido
- Descrição: ao abrir o app, a Início sugere o modo que o jogador não usa há 10 dias, com a frase "Faz um tempo que você não joga X". Só na abertura, sem notificação.
- Esforço: P · Impacto: 3
- Risco: tom de cobrança. Usar o tom Calmo do narrador. Como Clássico, Impostor e Onde Estou? não alimentam o progresso (achado 1), a sugestão precisa de outra fonte de dados.

### 4.9 Boas-vindas de volta
- Descrição: depois de 7 dias sem jogar, a primeira abertura mostra "O que mudou": novidades, a palavra do dia e uma revisão rápida de 3 itens. Com botão "Pular".
- Esforço: M · Impacto: 4
- Risco: a última jogada está em `ProgressState.streak.lastDay`, mas só conta Bandeiras e Forca. Quem joga só o Clássico parece ausente.

### 4.10 Conquistas do Quem é o Impostor?
- Descrição: cinco conquistas: vencer como agente 5 vezes, descobrir o impostor 5 vezes, vencer como impostor 3 vezes, vencer no nível Difícil e completar uma partida sem erro de votação.
- Esforço: M · Impacto: 4
- Risco: exige novos `ProgressEvent` em `SpyGame`, que hoje não emite nada. Precisa de teste de regra de vitória (`spyCaught`, `spyGuessed`) antes de contar.

### 4.11 Conquistas do Onde Estou?
- Descrição: conquistas por estrelas: 3 casos com três estrelas no nível Difícil, todos os casos do nível Fácil resolvidos e um caso sem nenhuma pista extra. As estrelas já ficam em `CaseProgressStore`.
- Esforço: M · Impacto: 4
- Risco: os dados ficam num armazenamento separado do `ProgressHub`. Sem uma ponte, o progresso duplica. O total de casos Difícil pode levar muito tempo para zerar.

### 4.12 Conquistas secretas
- Descrição: três conquistas com o título oculto até serem desbloqueadas, como jogar depois da meia-noite ou acertar uma bandeira sem dica. Até lá aparecem como "Conquista secreta".
- Esforço: P · Impacto: 3
- Risco: o VoiceOver não pode revelar o título oculto. Condições de horário usam o fuso de Brasília (`ProgressRules.brasilia`).

### 4.13 Diário de curiosidades
- Descrição: as 275 curiosidades de `KnowledgeBase/curiosidades.json` ganham uma página na aba Coleção. Cada curiosidade que aparece no resultado é guardada. A cada 25 lidas, um selo.
- Esforço: M · Impacto: 3
- Risco: a coleção só cresce se o texto das curiosidades for revisado. Sem revisão, ele não entra.

### 4.14 Temas de cor desbloqueáveis
- Descrição: três variações do acento (lime, coral e azul) liberadas por conquistas e trocadas em Ajustes. Não mudam o layout nem a leitura.
- Esforço: M · Impacto: 3
- Risco: cada tema precisa passar no contraste de `docs/roadmap-2.4.0/CONTRASTE.md`, inclusive no modo alto contraste. Tema que reprova o contraste sai da lista.

### 4.15 Título escolhido
- Descrição: o jogador escolhe qual título aparece no Progresso entre os que já ganhou.
- Esforço: P · Impacto: 2
- Risco: hoje há dois sistemas de título, o de nível (Curioso, Explorador, Detetive, Mestre) e o de detetive (Novato, Investigador, Inspetor, Lenda). Antes, é preciso unificar a lista para não confundir.

### 4.16 Pausa sugerida
- Descrição: depois de 30 minutos de jogo contínuo, aparece uma tela calma com "Hora de uma pausa" e o botão para continuar. Sem bônus e sem contar tempo no progresso.
- Esforço: P · Impacto: 2
- Risco: reduz o tempo de uso, o que pesa em retenção. Em troca, reforça o caráter saudável do app. Decidir se é padrão ligado ou opt-in.

### 4.17 Aviso de novo recorde
- Descrição: quando a pontuação da partida passa do recorde do Recordes, a tela de resultado mostra "Novo recorde", uma vez por partida, com o valor anterior.
- Esforço: P · Impacto: 3
- Risco: só funciona se o ranking estiver ligado, porque ele é opt-in (`RankingStore`). Com o ranking desligado, o aviso não aparece.

### 4.18 Mesmo baralho por código
- Descrição: o jogador gera um código curto com a semente de uma partida de Bandeiras. Quem digita o código joga as mesmas rodadas e compara o placar. Sem servidor, porque o código é a própria semente.
- Esforço: M · Impacto: 3
- Risco: códigos longos são digitados com erro. `FlagsEngine.makeMatch` já aceita um gerador próprio, mas é preciso garantir que a seed reproduz a mesma partida. Comparar placar abre espaço para disputa, já que não há prova de honestidade.

### 4.19 Linha do tempo de primeiras vezes
- Descrição: lista cronológica com as primeiras vezes do jogador: primeira partida, primeiro acerto, primeira Forca sem erro e primeira revisão. Usa a data `unlockedAt` das conquistas.
- Esforço: P · Impacto: 2
- Risco: só ganha força com conquistas suficientes. Hoje Clássico, Impostor e Onde Estou? não geram conquistas (achado 1).

### 4.20 Missão-relâmpago de 24 horas
- Descrição: uma missão extra por dia, com prazo até meia-noite de Brasília (por exemplo, "acerte 5 bandeiras hoje"). Vale 20 XP e não substitui as missões semanais.
- Esforço: P · Impacto: 3
- Risco: pressão e volta compulsiva. Definir teto de uma por dia e nenhuma punição por falhar.
