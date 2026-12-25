# Plano 2.5.0: Filmes, Marcas, Ajuda da Forca, botão Progresso e Impostor

Status: 2026-12-25, branch `release/2.5.0` (worktree `quem-sou-eu-apoio`, base `e850c71`, "Start 2.5.0"). Este arquivo não foi commitado. Filmes, Marcas e os ajustes do Impostor são feitos por outros agentes. O estado abaixo é o do commit base, conferido no código; o que já existe no worktree (não commitado) está marcado como tal.

Fontes da análise: `docs/roadmap-2.5.0/ideias-frente-*.md`, sobretudo a frente 3-4 (achados 1 e 2) e a frente 7-8 (item 7.1).

## Escopo

| # | Item | Estado no commit base | Critério de pronto |
|---|---|---|---|
| 1 | **Filmes** (`mode.movies`) | Sem tela. Dados prontos: `SubGames/filmes.json`, 150 itens. | Cartão em Jogar e na Início; uma rodada completa; progresso conta o acerto; captura `filmes-*` no CI. |
| 2 | **Marcas** (`mode.brands`) | Sem tela. Dados prontos: `SubGames/logos.json`, 100 marcas, pistas de texto (sem logotipo). | Mesmo critério de Filmes, com capturas `marcas-*`. A tela não diz "logo". |
| 3 | **Correção da Ajuda da Forca** | O texto da ajuda diz "Na Forca, de 2 a 6 jogadores". Não existe modo de grupo da Forca. | Nenhum texto do app ou da loja fala em grupo na Forca. |
| 4 | **Botão Progresso** (`home-progress`) | Fica no fim da Início, depois de "Sua coleção". Os testes de Acessibilidade e de Progresso rolam até ele (`tapAfterSwipingUp`). | Definido no iPhone depois de ver o problema (ver item 4 abaixo). |
| 5 | **Quick wins do Impostor** | Discussão fixa de 300 s (`SpyPassPlayGame.discussionSeconds`, `SpyPassPlay.swift:44`). | Tempo da discussão escolhível no lobby, com 300 s como padrão. O identificador `spy-discussion-time` já existe no worktree (não commitado). |

## Estado verificado no commit base

Dados e validação:
- `python3 -I scripts/validate_subgames.py` passa. Filmes: 150 itens, níveis 60/65/25. Marcas: 100 itens, níveis 42/47/11. Há 1 aviso: Marcas nível 3 tem 11 de 100 itens (11%), abaixo da faixa recomendada de 15%.
- Filmes: 15 categorias, pistas em 3 linhas de emoji (3 a 6 emojis por linha), dica em texto, ano entre 1900 e o ano atual.
- Marcas: 8 categorias, 4 pistas de texto por marca. `docs/roadmap-2.2.0/data/AUDITORIA_LOGOS.md` registra que o modo é só texto, sem imagem.
- Auditoria de Filmes (`docs/roadmap-2.2.0/AUDITORIA_FILMES.md`): revisão única feita por IA. A revisão cruzada humana está pendente.
- Revisão humana (`docs/roadmap-2.3.0/revisao-humana/`): nenhum item marcado. Filmes 0 de 150, Marcas 0 de 100, na coluna `ok?`.

Código:
- `SubGameKind` já tem `movies` e `brands` (`iosApp/Sources/SubGame/SubGameCore.swift:5`). A pontuação comum é `SubGameScoring.roundScore` (base 100, penalidade, piso 10).
- Progresso: `movies-8` e `brands-8` em `Progress2/ProgressCatalog.swift`, e conquistas `filmes-10`, `filmes-100`, `marcas-10`, `marcas-100`, além de `todos-os-jogos` e `diaria-todos`. Sem o modo, essas 6 conquistas não podem ser desbloqueadas, e as missões `movies-8` e `brands-8` entram em 4 das 6 janelas semanais. Achado detalhado em `ideias-frente-03-04.md`.
- `AnswerReportStore` já aceita os tipos `.movies` ("Qual o filme?") e `.brands` ("Qual é a marca?").
- No commit base, nenhum identificador `mode.movies`, `mode.brands`, `movies-*` ou `brands-*` existia. Hoje, no worktree (não commitado), eles estão em `iosApp/Sources/Movies`, `iosApp/Sources/Brands` e nos cartões de `GameViews.swift` e `RootView.swift`.

## Item 1 e 2: Filmes e Marcas

Contrato com o CI (`iosApp/UITests/MoviesBrandsScreenshots.swift`, já criado e conferido com o código do worktree):
- Cartões: `mode.movies` e `mode.brands` na aba Jogar (`tab.categories`); `home-card-movies` e `home-card-brands` na Início, como reserva.
- Filmes é digitação, não múltipla escolha: campo `movies-field`, envio `movies-submit`, sugestões `movies-suggestion-N`, pistas `movies-line-N`, dicas `movies-hint-genre` ou `movies-hint-line`, "Não sei" `movies-skip`, `movies-next` depois da resposta. O teste não digita, para não depender do teclado: encerra a rodada com "Não sei".
- Marcas é múltipla escolha: `brands-option-N` (4 opções), `brands-clue` (próxima pista), `brands-skip`, `brands-next`.
- Os dois modos começam direto na rodada, sem tela de início.
- Se os nomes mudarem, o teste não quebra: vira `debug-…` nas capturas e o print sai errado. Conferir de novo antes do primeiro run.

Decisões de produto a confirmar antes de codar:
- Marcas usa só as 4 pistas de texto. Não há imagem de marca no app, e a loja não deve prometer logotipos.
- Pontuação: reaproveitar `SubGameScoring` (100 base, penalidade, piso 10), como Bandeiras e Forca.
- Nível 3 de Marcas: aceitar os 11 itens ou revisar a distribuição (o validador avisa).
- Relato de resposta errada: já ligado nas duas telas (`AnswerReportButton`, no resultado de cada rodada). Conferir no iPhone.

## Item 3: Ajuda da Forca

- No commit base, o texto ficava em `iosApp/Sources/Views/GameViews.swift:1072`, dentro de `GameHelpView` (linhas 1031 a 1075). A frase era: "Na Forca, de 2 a 6 jogadores. Quem escreve a palavra vê a tela sozinho e depois passa o celular ao grupo para adivinhar junto."
- A origem é `store-kit/RELEASE_2.2.0.md` ("passa o celular para o grupo"). `docs/roadmap-2.4.0/LOJA.md:152` já registra que não há modo de grupo.
- Decisão recomendada para 2.5.0: tirar a frase. Implementar a Forca em turnos (ideia 7.2) fica para depois. No worktree, outro agente já tirou a frase e acrescentou "Só para um jogador." à Forca (diff não commitado). Falta confirmar no iPhone.
- A linha "Passa o celular" saiu da ajuda no worktree. Se o Impostor merecer uma linha, ela pode dizer 3 a 8 pessoas (`SpyPassPlay.minPlayers` e `maxPlayers`). Decidir antes do envio.
- Conferir também a ficha da loja (`LOJA.md`, seção 8) e a descrição nova, para não repetir o texto.
- O texto de ajuda da Forca no menu solo (`HangmanGameView.swift:147-150`) confere com a engine: 6 erros, 100 pontos por palavra, dica 20, letra revelada 15. Não precisa de mudança.

## Item 4: botão Progresso

- O botão `home-progress` é o "Progresso" ghost no fim da Início (`RootView.swift`, perto da linha 287). O cartão de chips `home-progress-chips` (linha 228) abre a mesma tela.
- Os testes já rolam até o botão, o que indica que ele fica abaixo da dobra. Confirmar no iPhone antes de mudar: com a tela da Início inteira, ele aparece sem rolar?
- Opções, só depois da confirmação: subir o botão para perto dos cartões de modo, ou deixar só o cartão de chips como entrada, se o botão for redundante. Não mudar sem a checagem.

## Item 5: quick wins do Impostor

- Já no worktree (não commitado): seletor "Tempo de discussão" no lobby do passa o celular (`SpyDiscussionTimePicker`, em `SpyPassPlayViews.swift`), com 1, 2 e 5 minutos (`SpyPassPlayGame.discussionChoices` = 60, 120 e 300 s). Padrão 300 s. Identificadores `spy-discussion-time` e `spy-discussion-time-<segundos>`.
- Falta: confirmar no iPhone que a discussão para no tempo escolhido e que a votação abre depois. Não há opção "sem cronômetro"; se ela for pedida, é outra decisão.
- Reduzir transparência (F6-12): `accessibilityReduceTransparency` não tem nenhum uso hoje. Só entra se sobrar tempo; o véu do app switcher precisa continuar cobrindo a tela.
- Fora deste plano: "desafio-surpresa" (7.13), elenco salvo (7.15) e placar da noite (7.3). Cada um mexe em dados ou em privacidade e exige texto novo na política.

## CI e capturas

- `ios-screenshots.yml` ganhou um bloco no fim: grava um vídeo por teste (`filmes.mp4`, `marcas.mp4`) e exporta as capturas. Artefatos: `filmes-marcas-videos` e `filmes-marcas-capturas`, com 14 dias de retenção.
- O workflow roda só por `workflow_dispatch`, em `macos-26`. Ele não foi executado ainda.
- A memória do projeto registra que, em outra versão (1.4.2), o CI e o TestFlight ficaram parados por cobrança do GitHub. Confirmar a conta antes de contar com o CI.
- Para subir o build ao TestFlight, rodar `ios-release.yml` com `upload_to_testflight=true`. Sem essa entrada, o build é só gerado.

## Riscos

1. **Identificadores mudam.** Os nomes foram conferidos no código do worktree em 2026-12-25, mas esse código não está commitado. Se mudarem, o CI não falha e os prints viram `debug-…`. Conferir antes do primeiro run do workflow.
2. **Conteúdo sem revisão humana.** O simulador não mostra resposta errada (regra da memória do projeto). Filmes e Marcas precisam de auditoria humana antes de publicar: os CSVs de `revisao-humana/` estão com 0 itens marcados. Atenção especial aos fatos de Marcas (a auditoria já corrigiu casos como Reebok) e às dicas de Filmes, que não podem trazer o título.
3. **Progresso sem registro.** Se o modo não chamar `ProgressHub.record`, as missões e conquistas novas continuam impossíveis. Vale o mesmo para o Impostor e para o Onde Estou?, que hoje não alimentam o progresso (achado 1).
4. **Texto da loja mentindo.** Não prometer Forca em grupo, logotipos em Marcas, IA nova ou métricas. Só publicar o que foi testado no iPhone.
4a. **Marca de terceiros na tela.** As opções de Marcas são nomes de marcas reais, e eles aparecem nos prints. O checklist da 2.4.0 proíbe marca de terceiros em tela. Decidir antes da loja: aceitar o risco com quem decide ou tirar esses prints (`store-kit/RELEASE_2.5.0.md`, seção c). Filmes mostra títulos nas opções; avaliar o mesmo ponto.
5. **Código não compilado neste ambiente.** O ambiente de trabalho é Linux, sem Xcode. `MoviesBrandsScreenshots.swift` e as mudanças de Swift ainda não foram compiladas. Primeiro passo: build no CI ou no Mac.
6. **Acessibilidade dos modos novos.** Os testes de acessibilidade cobrem Início, Bandeiras, Forca, Ajustes e Progresso. Filmes e Marcas ficam de fora até ganharem teste próprio, com Dynamic Type no tamanho máximo.

## Checklist de teste manual no iPhone

Antes de qualquer print ou envio, em build de TestFlight:

Filmes
- [ ] Cartão "Filmes" aparece na aba Jogar e na Início.
- [ ] A rodada mostra as 3 linhas de emoji sem cortar, com o campo "Digite o título".
- [ ] Sugestões aparecem ao digitar, e tocar numa envia o palpite.
- [ ] Palpite errado mostra aviso e a rodada segue. "Não sei" revela o título.
- [ ] As dicas de gênero e de década não revelam o título.
- [ ] Pontuação segue `SubGameScoring` (100 base, descontos por erro ou dica, piso 10).
- [ ] Resultado mostra "Próxima" e "Fechar".
- [ ] Relato de resposta errada grava e aparece na exportação em Ajustes.
- [ ] Com IA ligada e desligada, o narrador responde (Calmo, Zoeiro ou Sério).
- [ ] Modo avião: a rodada inteira funciona.
- [ ] VoiceOver lê as opções com o título completo.

Marcas
- [ ] 4 opções de marca e 4 pistas de texto. A pista extra mostra a próxima, e a opção certa encerra a rodada.
- [ ] Sem imagem de marca na tela.
- [ ] Nenhum texto diz "logo" nem "logotipo".
- [ ] Nível 3 foi aceito ou revisado.

Ajuda da Forca
- [ ] "Como jogar" não fala de grupo nem de "2 a 6 jogadores".
- [ ] A linha "Passa o celular" da Forca saiu. Se o Impostor ganhou uma linha, ela diz 3 a 8 pessoas.

Botão Progresso
- [ ] `home-progress` aparece sem rolar, ou o motivo para não aparecer está registrado.
- [ ] Toque abre a aba Progresso. Voltar mantém a Início.
- [ ] VoiceOver lê "Progresso, botão".
- [ ] Com Dynamic Type no tamanho máximo, o texto não corta.

Impostor
- [ ] O tempo da discussão aparece no lobby, com o padrão em 300 s.
- [ ] Cronômetro zera e a votação abre no tempo certo.
- [ ] Com 1 minuto escolhido, o cronômetro zera e a votação abre.
- [ ] Se Reduzir Transparência entrou, o Impostor e o véu continuam legíveis.

Geral
- [ ] `python3 -I scripts/validate_subgames.py` passa.
- [ ] Os 6 prints sugeridos em `store-kit/RELEASE_2.5.0.md` foram tirados do build final.
- [ ] O build do TestFlight tem o número gerado pelo CI.

## Ordem sugerida

1. Confirmar identificadores e decisões de produto dos itens 1, 2 e 5.
2. Corrigir a Ajuda da Forca (item 3), que é só texto.
3. Medir o botão Progresso no iPhone e decidir a mudança (item 4).
4. Filmes e Marcas, com progresso ligado e auditoria humana feita.
5. Quick win do Impostor (item 5).
6. Build no CI, workflow de capturas, checklist manual, texto final da loja.

## Fora do escopo da 2.5.0

- Forca em grupo (ideia 7.2).
- Qualquer mudança na IA no aparelho.
- Widget, Atalhos e exportação de progresso (frentes 5 e 9-10).
- Filmes e Marcas em iPad.
