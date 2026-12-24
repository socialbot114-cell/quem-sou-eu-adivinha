# Plano de localização (en / es)

Status na 2.3.0: preparatório. O app continua só em PT-BR e nada muda na tela.

- `L10n.tr(_:default:)` (`iosApp/Sources/Product/L10n.swift`) chama `NSLocalizedString` com o texto PT como `value`. Sem tabela, sai o PT.
- Ainda não existem `en.lproj/` nem `es.lproj/`. Serão criados na etapa de tradução.
- `project.yml` não foi alterado aqui. Para entrar no build, o dono do projeto precisa incluir os `.lproj` como recurso e adicionar `en` e `es` em `knownRegions`.

## Como a extração vai funcionar

1. Cada texto visível vira `L10n.tr("<chave>", default: "<texto PT atual>")`. As chaves estão na tabela abaixo.
2. Tabelas em `iosApp/Resources/en.lproj/Localizable.strings` e `iosApp/Resources/es.lproj/Localizable.strings`, uma linha por chave:
   `"home.cta.play" = "Play now";`
3. Textos com interpolação usam formato na chave. Exemplo: `L10n.tr("mode.free.count", default: "Todas as %lld personalidades")`, seguido de `String(format: …, count)`. Nunca concatenar frases traduzidas.
4. Alternativa mais barata, se preferir não trocar código: `Text("Jogar agora")` já procura a chave literal `"Jogar agora"` no bundle. Basta usar o texto PT como chave no `.strings`. A escolha tem que ser uniforme por tela. Para a 2.3.0, a recomendação é a chave com ponto para os 40 abaixo.
5. Não traduzir: nome do app ("Quem Sou Eu? Adivinha"), nome do mascote ("Princesa Detetive") e os preços, que já vêm localizados do StoreKit.
6. Revisão de tom com nativo antes de publicar. "Não existe resposta errada" e "Pense em alguém" são frases de voz do produto, não tradução literal.

## Os 40 textos mais visíveis (lidos do código em `iosApp/Sources`)

Critério: primeira tela, seletor de modos, primeira partida, resultado, privacidade, onboarding e apoio.

| # | Texto PT atual | Arquivo:linha | Chave sugerida |
|---|---|---|---|
| 1 | Quem sou eu? | Views/RootView.swift:197 | home.eyebrow |
| 2 | Sua próxima investigação começa aqui. | Views/RootView.swift:198 | home.subtitle |
| 3 | Pense em alguém. Eu sigo as pistas! | Views/RootView.swift:223 | home.tagline |
| 4 | Jogar agora | Views/RootView.swift:232 | home.cta.play |
| 5 | Continuar investigação | Views/RootView.swift:243 | home.cta.resume |
| 6 | Sua coleção | Views/RootView.swift:256 | home.section.collection |
| 7 | Progresso | Views/RootView.swift:275 | home.tab.progress |
| 8 | Ajustes | Views/RootView.swift:212 | home.a11y.settings |
| 9 | Desafio do dia | Views/Home2/DailyChallengeCard.swift:48 | daily.title |
| 10 | Escolha seu universo | Views/GameViews.swift:83 | modes.title |
| 11 | Quem está na sua cabeça? | Views/GameViews.swift:84 | modes.heading |
| 12 | Categorias menores deixam minhas pistas mais certeiras. | Views/GameViews.swift:88 | modes.hint |
| 13 | Modo livre | Views/GameViews.swift:160 | mode.free.title |
| 14 | Todas as %lld personalidades (`\(count)`) | Views/GameViews.swift:163 | mode.free.count |
| 15 | Outros modos | Views/GameViews.swift:96 | modes.others |
| 16 | Pergunta %lld (`\(n)`) | Views/GameViews.swift:516 | game.question |
| 17 | Não existe resposta errada. Use “Não sei” quando tiver dúvida. | Views/GameViews.swift:564 | game.hint.noWrongAnswer |
| 18 | Desfazer última resposta | Views/GameViews.swift:554 | game.undo |
| 19 | Enviar resposta | Views/GameViews.swift:852 | game.submit |
| 20 | Sair e salvar partida | Views/GameViews.swift:510 | game.exit.save |
| 21 | Como jogar | Views/GameViews.swift:526 | game.howto |
| 22 | Acertou! | Views/GameViews.swift:935 | result.won |
| 23 | Não foi dessa vez | Views/GameViews.swift:937 | result.lost |
| 24 | Compartilhar resultado | Views/GameViews.swift:947 | result.share |
| 25 | Jogar novamente | Views/GameViews.swift:951 | result.again |
| 26 | Escolher outra categoria | Views/GameViews.swift:952 | result.otherCategory |
| 27 | Continuar jogando | Views/GameViews.swift:1042 | dialog.continue |
| 28 | Descobertas | Views/GameViews.swift:1117 | progress.discovered |
| 29 | Perfil e ajustes | Views/GameViews.swift:1198 | profile.title |
| 30 | Jogue sem internet | Views/GameViews.swift:1211 | privacy.offline.title |
| 31 | Sem cadastro, anúncios ou rastreamento. O progresso é salvo localmente. | Views/GameViews.swift:1214 | privacy.offline.body |
| 32 | Privacidade em primeiro lugar | Views/GameViews.swift:1280 | privacy.title |
| 33 | Pular | Views/OnboardingView.swift:12 | onboarding.skip |
| 34 | Uma missão para você | Views/OnboardingView.swift:21 | onboarding.page1.title |
| 35 | Pense em alguém | Views/OnboardingView.swift:21 | onboarding.page2.title |
| 36 | Apoiar o jogo | Support/SupportCard.swift:53 | support.title |
| 37 | Pagar um café · %@ (`\(product.displayPrice)`) | Support/SupportCard.swift:66 | support.cta |
| 38 | Obrigado pelo apoio! | Support/SupportCard.swift:58 | support.thanks |
| 39 | Qual bandeira? | Views/GameViews.swift:241 | subgame.flags.title |
| 40 | Forca Brasileira | Views/GameViews.swift:242 | subgame.hangman.title |

## Textos novos da 2.3.0 (fora dos 40, já nascem com `L10n.tr` ou ficam em PT)

- Relato de resposta: "Resposta errada?", "Obrigado, salvo no aparelho", "Salvar relato", "Cancelar", "Fechar", "Opcional: qual seria a resposta certa?". Arquivo: `iosApp/Sources/Product/AnswerReportButton.swift`.
- Relatos exportados ficam em PT-BR de propósito: são para a equipe, não para o jogador.

## Próximos passos (ordem)

1. Trocar os 40 literais pelas chaves da tabela (via `L10n.tr`), sem mudar o texto PT.
2. Criar `en.lproj` e `es.lproj` com as chaves. Começar por en.
3. Dono do projeto: incluir os `.lproj` e `knownRegions` no `project.yml`.
4. Teste de tela em en e es no simulador, com atenção a estouro de texto em botões de 52 pt.
