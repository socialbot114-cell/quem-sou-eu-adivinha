# Roadmap 2.2.0: plano técnico dos novos sub-jogos

Documento de planejamento. Nenhum código de `iosApp/` foi alterado e nada foi commitado. As referências são `arquivo:linha` no worktree `quem-sou-eu-apoio` (branch `release/2.1.0`, HEAD `8789023`).

Novos sub-jogos: **Bandeiras** e **Forca** (2.2.0); **Filme** e **Logos em texto** (2.3.0); passa-o-celular em Bandeiras e Filme e Logos com imagem, se houver licença (2.4.0, sugerida).

---

## 1. Base e premissas

- **Versão.** Base: branch `release/2.1.0`, HEAD `8789023`. A versão em revisão na App Store é **2.1.0**, e `iosApp/project.yml` declara `MARKETING_VERSION: 2.1.0` e `CURRENT_PROJECT_VERSION: 45`. A 2.2.0 sai de `release/2.1.0` (tarefa 1 da seção 12). O build real do TestFlight vem de `run_number` no `ios-release.yml`. Notas antigas (`store-kit/RELEASE_1.5.0.md` e o registro de 2.0.0 (69)) são anteriores e não definem a base. Antes da Onda 1, confirmar na App Store Connect só o último build enviado, para não colidir.
- **Plataforma.** iOS 17 mínimo (`deploymentTarget`), só iPhone (`TARGETED_DEVICE_FAMILY: "1"`), Swift 5.0, sem dependências externas, funcionamento offline. A privacidade está publicada como "Data Not Collected" (`PROJECT_STATUS.md`). Os novos modos não podem quebrar isso: nada de rede, nada de conta.
- **IA.** Não é requisito. `GameAI.shared.isAvailable` (`iosApp/Sources/AI/GameAI.swift:16-28`) só vale com iOS 26 e FoundationModels. Os sub-jogos funcionam sem ela. Se usada, só como polimento opcional, com fallback.

---

## 2. Estado atual (o que foi lido)

### 2.1 Onde "Onde Estou?" é registrado

| Arquivo | Símbolo (linha) | Papel |
|---|---|---|
| `iosApp/Sources/Views/GameViews.swift` | `enum GameModeKind` (219); `case geo` em `title` (226), `subtitle` (234), `symbol` (242), `accent` (251) | Fonte única de texto e cor dos modos |
| `GameViews.swift` | `var badge` (256) | "Novo" para todo modo que não é `.classic` |
| `iosApp/Sources/Views/RootView.swift` | `@State showingGeo` (35) | Estado de apresentação |
| `RootView.swift` | `HomeView(... geo: { showingGeo = true })` (41-49, closure em 48) | Ligação com a Home |
| `RootView.swift` | `CategoryView(... onGeo: ...)` (51-55, closure em 54) | Ligação com a aba Jogar |
| `RootView.swift` | `.fullScreenCover(isPresented: $showingGeo) { GeoGameView() }` (74-76) | Apresentação em tela cheia |
| `RootView.swift` | `GameModeCard(kind: .geo, identifier: "home.geo", action: geo)` em `HomeModesSection` (91-107, linha 103) | Cartão da Home |
| `GameViews.swift` | `CategoryView.otherModes` (88-100), `mode.geo` (linhas 95-98) | Cartão na aba Jogar |
| `iosApp/Sources/Geo/GeoGameView.swift` | `struct GeoGameView` (5); progresso em `@AppStorage(CaseProgressStore.storageKey)` (8) | Tela do jogo |

### 2.2 Sources relevantes

- **Geo/** (7 arquivos; `GeoGame.swift` 1052 linhas, `GeoGameView.swift` 1311). Catálogo em Swift: `GeoCatalog` (`GeoGame.swift:143`) com 45 países e 35 cidades. A bandeira em emoji já existe: `GeoPlace.flag` (`GeoGame.swift:78`) monta o emoji a partir do ISO.
- **Spy/**. `SpyPassPlayGame` (`SpyPassPlay.swift:40`) com `Stage` (lobby, handoff, secret, discussion, vote, guess, result) já implementa o passa-o-celular. Reutilizáveis sem mudar visibilidade, porque são `internal`: `SpyPassLobbyForm` (`SpyPassPlayViews.swift:51`), `SpyModeSegmented` (:8), `SpySecretHoldCard` (:341), `SpySecretCardSurface` (:444), `SpyPassAvatar` (:1133), `SpyConfettiView` (:1186). São `private`, portanto não reutilizáveis: `SpyPassPage` (:230) e `SpyHandoffView` (:264).
- **Detective/**. `CaseProgressStore` (chave `"detective.progress.v1"`) e `DetectiveRank`. Usado só pelo Geo.
- **DesignSystem/**. `DesignSystem.swift`: `AnswerButtonStyle` (:127), `PrimaryButtonStyle` (:138), `SecondaryButtonStyle` (:156), `DSStatChip` (:175), `DSLightCanvas` (:245), `DSMascotView` (:262), modificador `dsCard`. `DSTokens.swift`: `DS.Color`, `DS.Space`, `DS.Motion`, `DS.Radius`.
- **Data/**. `KnowledgeStore.swift` carrega JSON de `Resources/KnowledgeBase` com `Bundle.main.url(forResource:withExtension:subdirectory:)`. `GeoPhotoStore` faz o mesmo com `GeoImages/manifest.json`.
- **Persistence/**. `ProgressStore` (modo clássico: pontos, sequência, acertos). Os sub-jogos ficam fora dele.
- **Não existem** `Flags`, `Logos`, `Movies`, `Hangman` nem `Resources/SubGames` neste worktree.

### 2.3 Testes e CI

- `iosApp/Tests`: 37 testes unitários (`GameEngineTests`, `ProgressStoreTests`). `iosApp/UITests`: 7 testes de UI (`QuemSouEuScreenshots`, `NewModesScreenshots`).
- O scheme `QuemSouEu` em `project.yml` tem `testTargets: QuemSouEuTests e QuemSouEuUITests`. Logo, `xcodebuild test` roda unitários **e** UI em cada execução.
- `ios.yml` dispara em `push` e `pull_request` **só para `main`**, ou por `workflow_dispatch`. Etapas: `validate_content.py`, `simulate_motor.py` com asserts (ideal ≥ 0,97; 10% de erro ≥ 0,94), `xcodegen`, build e testes.
- `ios-release.yml`: `workflow_dispatch` com `upload_to_testflight`. `BUILD_NUMBER` vem de `run_number`. Etapas: validate_content, testes, export IPA, artefato `quem-sou-eu-ios-<versão>-<build>`, upload TestFlight.
- `ios-screenshots.yml`: matriz iPhone 17, vídeo demo MP4 e um `record_mode` por modo (`testCaptureSpyMode`, `testCaptureGeoMode`, `testCapturePassPlayMode`).
- `screenshots.yml`: `-only-testing:QuemSouEuUITests/NewModesScreenshots`.
- `app-store-review.yml`: valida `store-kit/screenshots/iphone` (hoje 3 PNG: `01-home`, `02-categorias`, `03-jogo`) e submete com confirmação `SUBMIT <versão> (<build>)`.

### 2.4 Tamanho atual

- `iosApp/Resources`: **34,7 MB** em disco (34.737.423 bytes); **30,3 MB** em tar.gz, porque as imagens já vêm comprimidas. Maiores pastas: `GeoImages` 14 MB, `Assets.xcassets` 8,0 MB, `Characters` 7,1 MB, `KnowledgeBase` 4,2 MB (`character-expansion.json`), `Logo.png` 1,1 MB.
- O IPA não está no repositório. Medição oficial: artefato `quem-sou-eu-ios-<versão>-<build>` do `ios-release.yml`.

---

## 3. Arquitetura proposta

### 3.1 Pastas

```
iosApp/Sources/
  SubGame/     núcleo comum: protocolo, fase, placar, lobby, shell de tela cheia, progresso
  Flags/       FlagsRules, FlagsEngine, FlagsGameView                 (2.2.0)
  Hangman/     HangmanRules, HangmanEngine, HangmanGameView, HangmanFigure (Shape)  (2.2.0)
  Movies/      MoviesRules, MoviesEngine, MoviesGameView              (2.3.0)
  Logos/       LogosRules, LogosGameView (texto)                      (2.3.0; imagem na 2.4.0)
iosApp/Resources/SubGames/
  bandeiras.json   forca.json   filmes.json   logos.json
```

- `project.yml` já inclui `path: Sources`, então as pastas novas compilam sem editar o projeto.
- `Resources/SubGames` precisa de uma entrada nova em `project.yml`, do mesmo tipo de `Resources/KnowledgeBase`: `type: folder` e `buildPhase: resources`. Sem isso o JSON não entra no bundle e o teste de carga falha, como deve.
- Regra de separação: regras puras em `struct` (sem SwiftUI, testáveis); engine `@MainActor ObservableObject` que envolve as regras; view só mostra o estado.

### 3.2 Protocolo comum de sub-jogo

```swift
enum SubGameID: String, CaseIterable, Codable { case flags, hangman, movies, logos }
enum SubGamePlayMode: String, Codable { case solo, passAndPlay }

struct SubGameConfig: Equatable {
    let game: SubGameID
    let mode: SubGamePlayMode
    let rounds: Int
    let players: [String]            // solo: 1 nome; passa-o-celular: 2 a 8
}

enum SubGamePhase: Equatable {
    case lobby
    case handoff(round: Int, player: Int)   // "passe para Ana" (segredo do autor, na Forca)
    case playing(round: Int)
    case roundOver(round: Int)
    case finished
}

struct SubGameVerdict: Equatable {
    let points: Int
    let correct: Bool
    let reveal: String?              // resposta mostrada no fim da rodada
}

struct SubGameScoreboard: Equatable {
    var names: [String]
    var points: [Int]
    var leader: Int?                 // nil em empate
}

@MainActor protocol SubGameEngine: ObservableObject {
    associatedtype Puzzle: Identifiable & Sendable
    static var id: SubGameID { get }
    var phase: SubGamePhase { get }
    var currentPuzzle: Puzzle? { get }
    var scoreboard: SubGameScoreboard { get }
    func start(_ config: SubGameConfig)
    func submit(_ answer: String) -> SubGameVerdict   // quem tem a vez
    func nextRound()
}
```

- **`SubGameShell<Engine, Content>`** é a única tela de tela cheia dos sub-jogos. Renderiza por `phase`: lobby (`SubGameLobbyView`: solo ou passa-o-celular, nomes), handoff (`SpySecretHoldCard`), playing (`content(puzzle)`, fornecida pelo jogo), roundOver (placar e "Próxima"), finished (placar final e "Jogar de novo"). Também cuida da confirmação de saída no meio da partida, como o Spy faz com `isMidGame`.
- **`SubGameProgressStore`** guarda JSON em `@AppStorage("subgame.<id>.v1")`: `gamesPlayed`, `wins`, `bestScore`, com teto de histórico. **Não** soma pontos no `ProgressStore`: a métrica "acertos" da Home e os testes de sequência continuam intactos.
- **Normalização** de respostas: reutilizar `AITextRules.fold` (`GameAI.swift:131`) movendo a função para `SubGame/TextFold.swift`. Não importar de `AI/`. Alternativa já existente: `GeoCatalog.searchKey` (`GeoGame.swift:270`).
- **Não reaproveitar o `GeoGameView` nem o `CaseProgressStore`.** O Geo é preso a "casos" e estrelas. Compartilhar a chave `detective.progress.v1` misturaria rank e progresso. Reaproveitamos a ideia, não o código.

### 3.3 Regras de cada jogo (resumo; números iguais aos do SPECS.md)

Valem para os 4 jogos (SPECS, seção 0): rodada até 100; piso de acerto 10; erro e pista com custo fixo; rodada perdida ou pulada vale 0.

- **Bandeiras.** 4 opções: a certa e 3 distratores de `alternativas` (a lista de similares), depois do mesmo continente e nível, depois do mesmo nível. Pistas: 3 dicas em ordem (dica 1 grátis; dica 2 e dica 3 a −15) e primeira letra (−20). Pontuação: 100 − 25 × erros − pistas pagas, piso 10. Capital e cores vêm de `extras`; a capital com ressalva traz a outra em `extras.dica`, que não entra nas pistas.
- **Forca.** Palavra de 4 a 12 letras, sem espaço nem hífen, sem acento na chave (acento é aceito como "acao"). Solo: 5 palavras, em 5 categorias distintas, com níveis 1, 1, 2, 2 e 3. 6 erros = derrota. Letra repetida não gasta erro. Caractere fora de A-Z é ignorado. Pontuação: 100 − 12 × erros − 20 (dica) − 15 (letra), piso 10. Passa-o-celular: um jogador digita a palavra em campo mascarado (`SecureField`), depois passa o aparelho. A palavra tem 4 a 12 letras também nesse modo.
- **Filme (2.3.0).** 3 linhas de emoji (3-4, 4-5 e 5-6 emojis) e 2 pistas de texto (gênero e década), no total de 5 pistas. Palpite livre com aliases (título em português e original). Pontuação: 100 − 20 × erros − 10 por linha extra − 15 (gênero) − 15 (década), piso 10.
- **Logos em texto (2.3.0).** "Qual é a marca?" com 4 pistas de texto por marca: pista 1 grátis; pistas 2 a 4 a −15 cada. Opções: 4 marcas, a certa e 3 do mesmo setor. Pontuação: 100 − 25 × erros − 15 por pista paga − 20 (letra), piso 10. O nome da marca só aparece na revelação. Sem imagem de logo.

---

## 4. Carregamento dos JSONs em Resources

```
Resources/SubGames/bandeiras.json   (2.2.0)
Resources/SubGames/forca.json       (2.2.0)
Resources/SubGames/filmes.json      (2.3.0)
Resources/SubGames/logos.json       (2.3.0, só texto)
```

Origem: `docs/roadmap-2.2.0/build/*.json`, gerado por `docs/roadmap-2.2.0/tools/roadmap_convert.py` a partir de `data/*.json`. Esquema comum em `ESQUEMA_UNICO.md`: arquivo `{"version": 1, "origem": ..., "items": [...]}`; item com `id`, `nome`, `aliases`, `categoria`, `nivel`, `pistas[]`, `alternativas[]` e `extras` (campos específicos do jogo). Mapa de `SubGameID`: `flags` → `bandeiras.json`, `hangman` → `forca.json`, `movies` → `filmes.json`, `logos` → `logos.json`.

- `bandeiras.json` (120 itens): `id` é o ISO em minúsculas (`br`); `extras.iso` é `BR`; `pistas` são as 3 dicas; `alternativas` são os similares (2 ou 3 códigos, pool preferido dos distratores); `extras` traz `capital`, `coresDaBandeira` e `dica` (ressalva da capital, ou `null`).
- `forca.json` (650 palavras): `id` é a palavra normalizada em minúsculas (`casa`); `nome` tem acento; `pistas` tem 1 dica, sem a palavra nem um trecho de 5 letras dela; `extras.normalizada` é a chave de comparação (A a Z). Sem `aliases`. Ordenado por `id`: a palavra do dia é o índice (k × 311) mod 650 nessa ordem.
- `filmes.json` (150 títulos): `pistas` são as 3 linhas de emoji, em ordem (3-4, 4-5 e 5-6 emojis); `alternativas` são 3 ids de outros títulos; `extras.ano` e `extras.dica` (texto livre, fora das pistas). Gênero e década saem de `categoria` e `extras.ano`. Pistas escritas por nós, sem sinopse.
- `logos.json` (100 marcas): `pistas` são 4 textos (setor, origem, fatos e curiosidade, sem o nome); `alternativas` vazio, porque o sorteio usa a `categoria`; `extras` só com `categoria_original`. Sem cor e sem imagem (LOGOS.md).

**Carga.** `SubGameCatalog.load<T: Decodable>(_ path: String, as: T.Type) throws -> T`, com `Bundle.main.url(forResource:withExtension:subdirectory:)` e subdiretório `SubGames` (arquivos planos, sem pasta por jogo). Tipo comum `SubGameItem` com os 7 campos do esquema; `extras` é decodificado por jogo. Cada catálogo é `static let`, decodificado uma vez. Como o `QuemSouEuApp` já faz com `KnowledgeStore`, pode ser aquecido com `Task.detached`. Se falhar, a tela mostra o estado de `UnavailableCard` (`GameViews.swift:954`) e o teste de carga falha no CI.

**Validação.** `scripts/validate_subgames.py` (futuro), chamado logo após `validate_content.py` em `ios.yml` e `ios-release.yml`. Já existe `docs/roadmap-2.2.0/tools/roadmap_convert.py`, que faz as checagens de esquema e de spoiler e deve passar antes de copiar `build/` para o app:
- `version` igual a 1; ids únicos; campos obrigatórios.
- Bandeiras: ISO em lista de 249 códigos alfa-2 embutida no script; nome único; sem emoji para códigos não reconhecidos (bloqueia Kosovo `XK` e território sem bandeira própria, salvo lista de exceções); capital e cores presentes; 3 dicas; pelo menos 4 países por nível.
- Palavras: só A-Z após normalização; 4 a 12 letras; sem duplicata; dica que não contém a palavra nem um trecho de 5 letras dela; cada categoria com palavras dos níveis 1, 2 e 3.
- Filmes: título e título original não aparecem nas pistas (comparação normalizada); ano entre 1900 e o ano corrente; 3 linhas de emoji nas faixas 3-4, 4-5 e 5-6.
- Logos: exatamente 4 pistas; pelo menos 4 marcas por categoria.

**Fonte dos dados.** O dono do catálogo (agente Haiku A) não escreve de memória. Usa uma lista de referência versionada: lista de países-membros da ONU (193) e a tabela ISO 3166-1 para bandeiras, e a lista de palavras do próprio repositório para forca. Cada lote tem contagem-alvo, que o `validate_subgames.py` confere. Isso evita a entrega incompleta que a memória registra para subagentes sem fonte.

**Estado em 2026-12-22.** Bandeiras: 120 países, conferidos contra a ISO 3166-1 (meta de 193 ainda aberta). Forca: 650 palavras. Filmes: 150. Logos: 100. As auditorias estão nesta pasta (`data/AUDITORIA_*.md`, `AUDITORIA_FILMES.md`). Fatos e fontes ainda exigem revisão humana.

---

## 5. Pontos exatos de integração na Home

| # | Arquivo | Símbolo (linha) | Mudança |
|---|---|---|---|
| 1 | `iosApp/Sources/Views/GameViews.swift` | `enum GameModeKind` (219) | Casos `.flags`, `.hangman` (2.2.0); `.movies`, `.logos` (2.3.0). Preencher `title`, `subtitle`, `symbol`, `accent`. O compilador aponta todos os `switch`. |
| 2 | `GameViews.swift` | `var badge` (256) | Hoje "Novo" vale para todo modo que não é `.classic`. Trocar por `isNew`, controlado por versão, para que o selo saia depois de uma onda. |
| 3 | `iosApp/Sources/Views/RootView.swift` | `RootView` (28), `@State` (34-35) | Adicionar `@State showingFlags`, `showingHangman`, depois de `showingGeo`. |
| 4 | `RootView.swift` | `HomeView(...)` (41-49) e `CategoryView(...)` (51-55) | Novos closures `flags:` e `hangman:` (na 2.3.0, `movies:` e `logos:`); em `CategoryView`, `onFlags:` e `onHangman:`. |
| 5 | `RootView.swift` | `.fullScreenCover` (71-76) | Novos covers com `FlagsGameView()` e `HangmanGameView()`, ao lado do de `GeoGameView()`. |
| 6 | `RootView.swift` | `HomeView` (144-150) e `HomeModesSection(...)` (186) | Novas propriedades `let flags`, `let hangman`, repassadas a `HomeModesSection`. |
| 7 | `RootView.swift` | `HomeModesSection` (91-107) | Dois `GameModeCard(kind: .flags, identifier: "home.flags", action: flags).modeEntrance(delay: 0.24)` e `.hangman` com `identifier: "home.hangman"`, delay 0.30. |
| 8 | `GameViews.swift` | `CategoryView` (44-49), condição (61), `otherModes` (88-100) | `var onFlags`, `var onHangman` opcionais; cartões `mode.flags`, `mode.hangman`; a condição `if onSpy != nil \|\| onGeo != nil` passa a considerar os novos. |
| 9 | `iosApp/project.yml` | `sources` e `MARKETING_VERSION` (42) | Entrada `Resources/SubGames` (folder, resources); versão `2.2.0`. |
| 10 | `iosApp/UITests/NewModesScreenshots.swift` | `openMode` (386-390) | Aceitar `"flags"` e `"hangman"` (ids `mode.<kind>` e `home.<kind>`). |

Itens que **não mudam**: `Continuar investigação` (`RootView.swift:188-193`) continua só para o clássico; os sub-jogos não usam `interruptedRound` na 2.2.0. `SupportCard` (`GameViews.swift:1149`) fica no Perfil.

Efeito visual: a Home passa de 3 para 5 cartões de modo na 2.2.0 e 7 na 2.3.0 (contando Impostor e Onde Estou). Ver risco 5.

---

## 6. Testes necessários

### 6.1 Unitários (`iosApp/Tests`, arquivos novos)

| Arquivo | Cobertura | Testes (2.2.0) |
|---|---|---|
| `SubGameScoreboardTests.swift` | soma, empate sem líder, rotação de 2 a 8 jogadores, passa-o-celular | 8 |
| `SubGameProgressStoreTests.swift` | JSON corrompido vira padrão; `bestScore` só sobe; teto de histórico; roundtrip | 4 |
| `FlagsCatalogTests.swift` | ISO único; emoji com dois indicadores (comparar com `GeoPlace.flag`); nomes únicos; 4 opções (a certa e 3 distratores do mesmo nível, nunca iguais à resposta); capital e cores presentes; dica de ressalva fora das pistas; seed fixa reproduz | 10 |
| `FlagsEngineTests.swift` | pontuação: 100 − 25 × erros − 15 (dica 2) − 15 (dica 3) − 20 (letra), piso 10; avanço de rodada; fim de partida | 5 |
| `HangmanRulesTests.swift` | "ação" aceita "acao"; letra repetida não gasta erro; 6 erros = derrota; palavra completa = vitória; caractere fora de A-Z ignorado; pontuação: 100 − 12 × erros − 20 − 15, piso 10 | 8 |
| `HangmanCatalogTests.swift` | `forca.json` carrega; dica sem a palavra nem trecho de 5 letras; palavras únicas; 4 a 12 letras, sem espaço; ordem por `id`; palavra do dia = índice (k × 311) mod 650 para datas fixas; cada categoria com níveis 1, 2 e 3 | 6 |
| `FlagsCatalogTests` e `HangmanCatalogTests` (carga do bundle) | o JSON está no bundle de teste | 4 (inclusos acima) |

Total da 2.2.0: **≈ 41 unitários novos**. Na 2.3.0: `MoviesCatalogTests` e `LogosCatalogTests` (título fora das pistas, anos, linhas de 3-4, 4-5 e 5-6 emojis, 4 pistas por marca, aliases sem colisão), ≈ 20 novos.

Regressão: `GameEngineTests` e `ProgressStoreTests` passam sem alteração. Não mexer em `simulate_motor.py`.

### 6.2 UI (`iosApp/UITests`)

- **`SubGamesSmokeTests.swift`** (novo, 2.2.0, 3 testes): `testHomeShowsFlagsAndHangmanCards` (`home.flags`, `home.hangman`); `testFlagsOneRoundAnswersAndReturnsHome`; `testHangmanLosesAfterSixErrors`.
- **`NewModesScreenshots.swift`**: `testCaptureFlagsMode` e `testCaptureHangmanMode` (2 testes; capturas e vídeos).
- **Limite:** no máximo 5 UI novos na 2.2.0 (3 do smoke e 2 de captura), porque o scheme roda todos em cada PR.
- **Determinismo.** Argumentos de execução `-subgame.seed <Int>` e `-subgame.fixedWord <String>` são lidos só em `#if DEBUG`, para os testes escolherem sempre a mesma bandeira e palavra.
- **Acessibilidade.** VoiceOver lê o nome do país, não só o emoji. A forca anuncia "Letra X, restam N erros". Dynamic Type em XXL não corta o teclado. Reduzir movimento desliga a animação do boneco. Rótulos e `accessibilityIdentifier` seguem o padrão de `GameModeCard`.
- **Manual.** iPhone físico (VoiceOver, XXL, modo escuro); um simulador de iOS 17, porque o CI escolhe o iPhone mais novo e o alvo mínimo é 17.

---

## 7. Impacto no CI, nas capturas e nos vídeos

| Item | Mudança | Observação |
|---|---|---|
| `ios.yml` | Passo `python3 scripts/validate_subgames.py` após "Validate content". Testes novos entram no mesmo `xcodebuild test`. | Só roda em PR para `main`. A branch `release/2.2.0` precisa de PR para `main` ou de `workflow_dispatch`. |
| `ios-release.yml` | Mesmo passo de validação. | Usar `upload_to_testflight=true`. Sem a flag o build não sobe (memória). |
| `ios-screenshots.yml` | Dois `record_mode` novos: `testCaptureFlagsMode` → `bandeiras.mp4`, `testCaptureHangmanMode` → `forca.mp4`. 2.3.0: `testCaptureMoviesMode` → `filme.mp4`. | Hoje são três chamadas fixas. |
| `screenshots.yml` | Nada, se os testes ficarem em `NewModesScreenshots`. | O `-only-testing` pega a classe inteira. |
| `app-store-review.yml` | Revalidar `store-kit/screenshots/iphone`. | `01-home` e `02-categorias` mudam porque a Home ganha cartões; recapturar. |
| `simulate_motor` (Evaluate offline engine) | Nenhum. | O motor de Quem Sou Eu não é tocado. |
| Capturas | Pasta nova `docs/prints-2.2.0/`. | `prints/` são referências de design e não sobem. `docs/prints-2.1.0` existe só no repositório principal, não neste worktree. |
| Regra de capturas (`docs/SCREENSHOT_CAPTURE.md`) | Sem logos de terceiros e sem fotos com copyright. | Logos e pôsteres ficam fora das capturas; é um dos motivos de o Logos ser texto na 2.3.0. |
| Créditos | Imagem nova entra em `docs/content/image-credits.json`. Bandeira em emoji não exige crédito. | `CreditsView` (`GameViews.swift:1228`) ganha linha se houver fonte externa de dados. |

---

## 8. Ordem de entrega em 3 ondas

**Onda 1: 2.2.0 (Bandeiras + Forca + núcleo).**
- Entra: `SubGame/` (protocolo, shell, lobby solo e passa-o-celular, placar, progresso); Bandeiras solo (4 opções, 3 dicas); Forca solo e passa-o-celular.
- Não entra: passa-o-celular em Bandeiras; Filme; Logos.
- Por que: não dependem de imagem licenciada, quase não aumentam o app, e a Forca com passa-o-celular valida o handoff cedo, usando `SpySecretHoldCard`.
- Gate: `validate_subgames.py` verde; auditoria de 100% das bandeiras e palavras; testes; capturas; TestFlight.

**Onda 2: 2.3.0 (Filme + Logos em texto).**
- Filme: 150 títulos; 3 linhas de emoji (3-4, 4-5 e 5-6) e, como pistas de texto, gênero e década; palpite com aliases; sem pôsteres.
- Logos em texto: sem imagem de logo. Nome de marca em texto é uso nominativo em quiz; imagem de logo exige licença de cada marca e o guia de capturas proíbe logos de terceiros.
- Gate extra: parecer sobre direitos e fontes das pistas (tarefa 24). Se não passar, Logos sai da 2.3.0 sem atrasar Filme.

**Onda 3: 2.4.0 (sugerida, aprofundamento).**
- Passa-o-celular em Bandeiras e Filme, com o lobby compartilhado.
- Logos com imagem somente com licença verificada ou arte própria em vetor, com entrada em `image-credits.json`.
- Home compacta (agrupar modos) se a altura passar de uma tela no iPhone SE.
- Medir o IPA real e atualizar a seção 9.

---

## 9. Estimativa de tamanho do app

Valores estimados, exceto os JSON, medidos no build de 2026-12-22. A medição final é o IPA do `ios-release.yml`.

| Item | 2.2.0 | 2.3.0 | 2.4.0 |
|---|---|---|---|
| `bandeiras.json` (120 itens, com capital e cores) | ≈ 80 KB | | |
| `forca.json` (650 palavras) | ≈ 235 KB | | |
| `filmes.json` (150 títulos) | | ≈ 100 KB | |
| `logos.json` (100 marcas, 4 pistas, texto) | | ≈ 56 KB | |
| Código Swift novo (≈2.500 a 3.500 linhas) | ≈ 0,3 a 0,6 MB de binário | ≈ 0,2 a 0,3 MB | |
| Logos em imagem (≈120 PNG de 10 a 20 KB) | | | ≈ 1,5 a 2,5 MB, só se licenciado |
| **Acréscimo estimado** | **≈ 0,6 a 0,9 MB** | **≈ 0,4 MB** | **até ≈ 2,5 MB** |

Os JSON são os de `build/`, gerados com indentação (o app pode gravar sem ela e pesar menos).

Base medida: `Resources` 34,7 MB em disco. O pior caso soma cerca de 3,5 a 4 MB (≈ 10% dos 34,7 MB de `Resources`).

Alternativas descartadas: bandeiras em imagem SVG (≈195 × 3 a 8 KB, ≈ 1 a 1,5 MB, e cada fonte pede crédito); pôsteres de filme (≈ 9 MB para 150 pôsteres de 60 KB, e direitos autorais).

---

## 10. Riscos

| # | Risco | Probabilidade / impacto | Mitigação |
|---|---|---|---|
| 1 | Dados errados (capitais, anos, palavras). O simulador não mostra resposta errada (memória). | Alta / alto | `validate_subgames.py` + auditoria humana de 100% de bandeiras e palavras e de pelo menos 20% de filmes e marcas, registrada nesta pasta. |
| 2 | Direitos de marca e de pôsteres (App Store 5.2.1). | Média / alto | Logos em texto na 2.3.0; imagem só com licença; sem pôsteres. |
| 3 | Bandeira em emoji ausente para Kosovo (`XK`, não ISO) e territórios. | Média / baixo | Validação bloqueia; lista de exceções explícita. |
| 4 | Regressão no Spy ao reutilizar `SpyPassLobbyForm`, `SpySecretHoldCard`. | Baixa / alto | Não alterar esses arquivos; `testCapturePassPlayMode` cobre o fluxo. |
| 5 | Home longa (3 para 5 cartões na 2.2.0, 7 na 2.3.0) empurra "Continuar investigação" e "Sua coleção". | Alta / médio | Medir em iPhone SE e 16 Pro; "Jogar agora" sempre visível; Onda 3 compacta. |
| 6 | Tempo de CI. O scheme roda UI em todo PR. | Média / médio | Máximo 5 UI novos na 2.2.0; medir o job antes e depois. |
| 7 | Colisão de número de build: a base é `release/2.1.0`, com 2.1.0 em revisão (build 45 no `project.yml`). | Baixa / alto | Confirmar o último build na App Store Connect antes da Onda 1 (tarefa 1). |
| 8 | CI e TestFlight bloqueados por cobrança do GitHub (memória, 1.4.2). | Média / alto | Confirmar que Actions e TestFlight estão liberados antes de contar com eles. |
| 9 | Alvo iOS 17: APIs novas de SwiftUI. | Baixa / médio | `#available` com fallback; teste no simulador de iOS 17. |
| 10 | Persistência em `@AppStorage` cresce. | Baixa / baixo | Teto de histórico (50 entradas). |
| 11 | Forca com acento e teclado pt-BR. | Média / baixo | Normalização testada; teclado com ç e acentos; teste manual. |

---

## 11. Checklist de release (por onda)

- [ ] Base e versão confirmadas: `MARKETING_VERSION` e último build na App Store Connect.
- [ ] `validate_content.py` e `validate_subgames.py` verdes.
- [ ] Auditoria de dados registrada nesta pasta: 100% de bandeiras e palavras; 20% de filmes e marcas; títulos e anos 100%.
- [ ] Unitários e UI verdes em `ios.yml` (PR para `main` ou `workflow_dispatch`).
- [ ] Teste manual: iPhone físico, VoiceOver, Dynamic Type XXL, modo escuro, Reduzir movimento; simulador de iOS 17.
- [ ] Capturas do build assinado em `docs/prints-<versão>/`: `01-home` e `02-categorias` recapturados; um print por modo novo. Revalidar `store-kit/screenshots/iphone`.
- [ ] Vídeos por modo (`ios-screenshots.yml`).
- [ ] `store-kit/RELEASE_<versão>.md` com notas em pt-BR (até 4.000 caracteres) e créditos atualizados.
- [ ] `ios-release.yml` com `upload_to_testflight=true`. Anotar build e tamanho do IPA.
- [ ] `app-store-review.yml`: inspeção e depois `SUBMIT <versão> (<build>)`.
- [ ] Commits só quando o usuário pedir.

---

## 12. Coordenação e tarefas (dono sugerido: agente Haiku A a F)

Donos e áreas, para evitar conflito de arquivos:
- **A**: `docs/roadmap-2.2.0/data/*.json`, `tools/roadmap_convert.py`, `build/*.json`, `Resources/SubGames/*`, `scripts/validate_subgames.py`, auditoria de dados.
- **B**: `Sources/SubGame/*`, testes de placar e progresso.
- **C**: `Sources/Flags/*`, `Sources/Movies/*` (2.3.0) e testes deles.
- **D**: `Sources/Hangman/*`, `Sources/Logos/*` (2.3.0) e testes deles.
- **E**: `RootView.swift`, `GameViews.swift`, `project.yml`, `NewModesScreenshots.swift`, `SubGamesSmokeTests.swift`. Só E edita esses arquivos.
- **F**: `.github/workflows/*`, `store-kit/*`, `docs/prints-*`, release e App Store.

| # | Onda | Tarefa | Dono | Depende de |
|---|---|---|---|---|
| 1 | 2.2.0 | Confirmar base: versão, último build enviado, branch `release/2.2.0` a partir de `release/2.1.0` | F | — |
| 2 | 2.2.0 | `SubGame/`: `SubGameID`, `SubGameConfig`, `SubGamePhase`, `SubGameVerdict`, `SubGameScoreboard` | B | 1 |
| 3 | 2.2.0 | `SubGameProgressStore` (`subgame.<id>.v1`, teto de histórico) e testes | B | 2 |
| 4 | 2.2.0 | `SubGameShell` e `SubGameLobbyView` (solo e passa-o-celular), handoff com `SpySecretHoldCard` | B | 2 |
| 5 | 2.2.0 | `bandeiras.json`: 120 países hoje (feito; meta de 193 da ONU em aberto), com ISO, aliases, continente, 3 dicas, capital e cores em `extras`, nível | A | 1 |
| 6 | 2.2.0 | `forca.json`: 650 palavras pt-BR (feito), 10 categorias, níveis 1 a 3, dica | A | 1 |
| 7 | 2.2.0 | `scripts/validate_subgames.py` (A); passo correspondente em `ios.yml` e `ios-release.yml` (F) | A | 5, 6 |
| 8 | 2.2.0 | `FlagsRules` e `FlagsEngine` (distratores, dicas, pontuação) e testes | C | 2, 5 |
| 9 | 2.2.0 | `FlagsGameView` (4 opções, dicas, VoiceOver com nome) | C | 4, 8 |
| 10 | 2.2.0 | `HangmanRules` (normalização, erros, vitória e derrota) e testes | D | 2, 6 |
| 11 | 2.2.0 | `HangmanGameView`, `HangmanFigure`, passa-o-celular com `SecureField` | D | 4, 10 |
| 12 | 2.2.0 | Integração: `GameModeKind`, `RootView`, `HomeView`, `HomeModesSection`, `CategoryView.otherModes` (seção 5) | E | 9, 11 |
| 13 | 2.2.0 | `project.yml`: `Resources/SubGames` e `MARKETING_VERSION` 2.2.0 | E | 5, 6 |
| 14 | 2.2.0 | `SubGamesSmokeTests` (3 testes) e `openMode` em `NewModesScreenshots` | E | 12 |
| 15 | 2.2.0 | Auditoria de dados das bandeiras e palavras (100%), registrada nesta pasta | A | 5, 6 |
| 16 | 2.2.0 | Teste manual: iPhone físico, VoiceOver, XXL, escuro, simulador de iOS 17 | F | 14 |
| 17 | 2.2.0 | Capturas (`01`, `02` recapturados; novos modos) e vídeos (`bandeiras.mp4`, `forca.mp4`) | F | 16 |
| 18 | 2.2.0 | `store-kit/RELEASE_2.2.0.md`, TestFlight com `upload_to_testflight=true`, tamanho do IPA | F | 17 |
| 19 | 2.3.0 | `filmes.json`: 150 títulos (feito), 3 linhas de emoji (formato em ESQUEMA_UNICO.md) | A | 18 |
| 20 | 2.3.0 | `MoviesRules`, `MoviesGameView` (pistas em sequência, aliases) e testes (título fora das pistas) | C | 4, 19 |
| 21 | 2.3.0 | `logos.json` em texto (sem imagem): 100 marcas, 4 pistas cada (feito) | A | 19 |
| 22 | 2.3.0 | `LogosRules` e `LogosGameView` em texto, reutilizando o motor de pistas do filme | D | 20, 21 |
| 23 | 2.3.0 | Integração `.movies` e `.logos` (seção 5) e 2 UI smoke | E | 20, 22 |
| 24 | 2.3.0 | Parecer de direitos sobre nomes de marca e fontes de pistas | F | 21 |
| 25 | 2.3.0 | Auditoria de filmes e marcas (títulos e anos 100%; 20% de pistas por humano) | A | 19, 21 |
| 26 | 2.3.0 | Capturas e vídeos da 2.3.0 (sem pôsteres e sem logos) e release | F | 23, 25 |
| 27 | 2.4.0 | Passa-o-celular em Bandeiras e Filme, com o lobby compartilhado | B | 26 |
| 28 | 2.4.0 | Logos com imagem, só com licença verificada ou arte em vetor; `image-credits.json` | A | 24 |
| 29 | 2.4.0 | Home compacta (agrupamento de modos), se passar de uma tela no iPhone SE | E | 26 |
| 30 | 2.4.0 | Medir IPA real e atualizar a seção 9 | F | 18, 26 |

Carga por dono: A 8 tarefas, B 4, C 3, D 3, E 5, F 7.
