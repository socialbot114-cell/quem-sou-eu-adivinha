# Quem Sou Eu? 1.5.0: notas de lançamento

Versão: 1.5.0 (`MARKETING_VERSION` em `iosApp/project.yml`). O build segue o `run_number` do CI.
Branch: `feature/quem-e-o-espiao`. Este arquivo não foi commitado.

## (a) Novidades nesta versão (App Store, pt-BR)

Limite da App Store: 4000 caracteres. Este texto tem 846 caracteres.

```text
Dois modos novos para jogar em grupo ou sozinho:

Quem é o Impostor?
Um local secreto, um impostor que não sabe onde está e bots que digitam, reagem e desconfiam. Dê pistas, interrogue, vote e desmascare o impostor antes que ele escape.

Onde Estou?
Casos de detetive com fotos de lugares reais e créditos no app. Examine pistas, anote no caderno, acuse com o grau de confiança que tiver e suba de patente: Novato, Investigador, Inspetor e Lenda.

Inteligência no seu iPhone
Com iOS 26 e Apple Intelligence ativada, os bots falam de forma mais natural e o app entende melhor suas respostas. Tudo roda no aparelho, sem enviar nada. Sem Apple Intelligence, o jogo segue normalmente, sem internet.

Mais acessível e mais bonito
VoiceOver mais claro, contraste maior e visual refinado.

Obrigado por jogar! Sua opinião ajuda a melhorar o Quem Sou Eu?
```

## (b) Descrição do PR

Título sugerido: `Release 1.5.0: modos Quem é o Impostor? e Onde Estou? com IA no aparelho`

Dados do diff (`git diff --stat main...HEAD`): 268 arquivos, cerca de 606 mil linhas adicionadas e 3,9 mil removidas. A maior parte são JSON de catálogo. Os commits (`git log --oneline main..HEAD`) são 31.

```markdown
## Resumo

Prepara a 1.5.0 (`MARKETING_VERSION` 1.5.0 em `iosApp/project.yml`; o build segue o `run_number` do CI). Traz os modos **Quem é o Impostor?** e **Onde Estou?**, a camada de IA no aparelho com fallback offline completo, e polimento de acessibilidade e visual.

**Escopo do diff:** a branch parte de `main` em `b0a8951` (release/1.2.5). Por isso o PR também carrega os commits das versões 1.2.6 a 1.4.2, que ainda não estão em `main`. A 1.4.2 (`fe2231c`) entra junto nesta versão.

## Por área

### Quem é o Impostor? (Spy)
- `Spy/SpyGame.swift`: lógica da partida, 40 locais, personas de bots, dificuldade, marcas de suspeita e palpite final do impostor-bot.
- `Spy/SpyGameView.swift`: fases de revelação, pistas, interrogatório, votação, apuração, palpite e resultado. Bots digitam antes de falar e reagem às pistas. Há revelação dramática, tela "como jogar" e estatísticas locais de vitórias (`@AppStorage`).

### Onde Estou? (Geo)
- `Geo/GeoGame.swift` e `Geo/GeoGameView.swift`: partidas por lugar (países e cidades), níveis e pistas.
- `Geo/GeoPhotoStore.swift` e `Resources/GeoImages/manifest.json`: 80 fotos empacotadas no app (45 países, 35 cidades), sem download em tempo de execução.
- `Geo/GeoPhotoCreditsView.swift`: créditos com autor, licença e links para a página de cada foto no Wikimedia Commons.

### Casos de detetive (Detective e Geo)
- `Detective/`: caderno (`DetectiveNotebook`), cartões de pista (`DetectiveClueCard`), grade de suspeitos, acusação com grau de confiança (`ConfidenceAccusePanel`), explicação do caso e recompensa.
- `Geo/GeoInvestigation*.swift` e `Geo/GeoCaseViews.swift`: investigação do caso e telas de caso.
- `Detective/CaseProgressStore.swift`: progresso guardado como JSON em `@AppStorage`; patentes Novato, Investigador, Inspetor e Lenda.

### IA no aparelho (AI)
- `AI/GameAI.swift`: fachada. `isAvailable` só é verdadeiro com iOS 26+, framework presente e modelo `.available`.
- `AI/GameAIEngine.swift`: Foundation Models com saída `@Generable`. Uma sessão por chamada, limite de 4 s, erro vira nil.
- Usos: escolha da pista dos bots, falas e reações, respostas a perguntas, interpretação de respostas livres e reescrita de pistas. A IA não cria fatos: o motor decide o que é verdade.
- Sem IA, todos os métodos devolvem nil e o jogo segue pelo caminho de sempre. O deployment target continua iOS 17.0.
- Nenhuma chamada de rede no código Swift (nenhum `URLSession` em `iosApp/Sources`).

### Motor e dados
- `GameEngine/GameEngine.swift`: piso de verossimilhança 0,14 (1.4.2). `Persistence/ProgressStore.swift`: leitura de progresso mais segura (1.4.2).
- Testes: `Tests/GameEngineTests.swift` (139 linhas alteradas) e `Tests/ProgressStoreTests.swift` (+18 linhas).
- Catálogo: expansão de personagens (`KnowledgeBase/character-expansion.json`), animais, futebol e cinema/esportes; curadoria 1.4.1 (`scripts/curadoria_1_4_1.py`) e onda 1.4.0 (`scripts/wave140*`).

### Interface e acessibilidade (Views, DesignSystem, Support)
- Cartões de modo anunciados como botões no VoiceOver; ordem de leitura corrigida (1.4.2).
- Contraste e fluxo revisados nos modos novos. Vibração (haptics) no Onde Estou?.
- `DesignSystem/DesignSystem.swift`, `DesignSystem/CharacterPortrait.swift`, `Views/RootView.swift`, `Views/GameViews.swift`, `Views/OnboardingView.swift`.
- `Support/SupportCard.swift`: apoio opcional "Pagar um café" (produto consumível `br.com.quemsoueu.adivinha.apoio.cafe2`). Não libera nada no jogo. Depende do produto criado na App Store Connect.

### Testes de UI e capturas (UITests)
- `UITests/NewModesScreenshots.swift` (novo): roteiro que percorre os dois modos novos e tira as capturas. Não tem asserções: um passo que falha vira linha no log e anexo de depuração.
- `UITests/QuemSouEuScreenshots.swift`: ajustes de toque e de detecção de digitação dos bots.

### CI (.github/workflows)
- `ios.yml`: a avaliação offline do motor usa `scripts/simulate_motor.py` com amostra fixa (seed 42). Limiares: primeiro palpite ≥ 0,97 no cenário ideal e acerto final ≥ 0,94 com 10% de erros. Substitui `evaluate_offline.py`, que levava horas com este catálogo.
- `ios.yml`: passo de Python para o avaliador. O passo de Xcode Cloud só roda com `run_xcode_cloud`.
- `ios-release.yml`: o upload do IPA usa `continue-on-error`, porque a cota de armazenamento do GitHub pode estar cheia.
- `app-store-review.yml`: roda em `ubuntu-latest` (só Python). O default de `app_version` ainda é 1.4.2 e precisa ir para 1.5.0.
- `screenshots.yml` (novo, manual): captura as telas dos modos novos e publica o artifact `new-modes-screenshots` por 3 dias.

### Ativos e créditos (Resources)
- `iosApp/Resources/GeoImages/`: 80 JPGs e `manifest.json`. Licenças: CC0 (12), CC BY (17) e CC BY-SA (51). Cada entrada tem título, autor, página no Commons, licença e link da licença.
- Conferido no manifest: 80 entradas, todos os arquivos presentes, nenhum campo obrigatório vazio.

### Versão
- `iosApp/project.yml:42`: `MARKETING_VERSION` 1.4.3 para 1.5.0. `Info.plist` usa `$(MARKETING_VERSION)`.
- `scripts/trigger_xcode_cloud_build.py:22` e `scripts/app_store_connect_release.py:26`: versão padrão para 1.5.0.

## Como testar
1. `cd iosApp && xcodegen generate`
2. Testes unitários: `GameEngineTests` e `ProgressStoreTests`.
3. Captura de tela no simulador: `xcodebuild test -only-testing:QuemSouEuUITests/NewModesScreenshots`.
4. Aparelho: iOS 26 com Apple Intelligence ativada, iOS 26 sem IA e iOS 17 (mínimo).

## Antes do merge
- [ ] Atualizar `.github/workflows/app-store-review.yml` (default `app_version`) para 1.5.0.
- [ ] Auditoria manual das fotos e das pistas do Onde Estou? (o simulador não detecta resposta errada).
- [ ] Confirmar que o CI passou com os novos limiares de `ios.yml`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
```

## (c) Checklist antes de enviar para revisão

### Privacidade
- [ ] Rótulo de privacidade continua "Dados não coletados". Conferir o texto exato na App Store Connect.
- [ ] Base no código: `iosApp/Resources/PrivacyInfo.xcprivacy` com `NSPrivacyTracking` falso, `NSPrivacyCollectedDataTypes` vazio e UserDefaults (CA92.1), o único motivo de API declarado. Não há `URLSession` em `iosApp/Sources`.
- [ ] A IA no aparelho não envia nada. A compra do café passa pelo StoreKit, da Apple.
- [ ] Se o app passar a usar rede, refazer o rótulo.

### Créditos das fotos
- [ ] A tela de créditos (`Geo/GeoPhotoCreditsView.swift`, linkada em `Views/GameViews.swift:1151`) abre e mostra 80 entradas (45 países e 35 cidades), com autor, licença e link para o Commons.
- [ ] Abrir uma amostra de links no aparelho e conferir autor e licença contra a página do Commons.
- [ ] A tela avisa que as fotos foram redimensionadas e recomprimidas. As licenças CC BY pedem que as alterações sejam indicadas.

### Testes em aparelho
- [ ] iOS 26 com Apple Intelligence ativada: os dois modos funcionam, os bots respondem sem travar (limite de 4 s) e a partida termina.
- [ ] iOS 26 sem Apple Intelligence, ou em aparelho sem suporte: os dois modos completos, sem IA.
- [ ] iOS 17 (mínimo do projeto): o app abre e os modos funcionam sem o framework de IA.
- [ ] VoiceOver nos cartões de modo, nas pistas e nas acusações do Onde Estou?.
- [ ] Modo escuro nas telas novas.

### Capturas e vídeos
- [ ] `store-kit/screenshots/iphone/` tem só 3 capturas antigas (01-home, 02-categorias, 03-jogo), sem os modos novos. Refazer.
- [ ] Capturas pelo workflow `screenshots.yml` (artifact `new-modes-screenshots`, 3 dias) ou manualmente em iPhone. Se o GitHub Actions estiver bloqueado, capturar à mão.
- [ ] Não há vídeo de prévia no repositório. Se for gravar, usar um aparelho com Apple Intelligence.

### Classificação etária
- [ ] Revisar o questionário na App Store Connect. Uma busca por palavras de crime e violência nos textos de Geo e Detective não encontrou nada. Isso não substitui a revisão.
- [ ] O app não tem web aberta nem conteúdo publicado por usuários.

### Conteúdo e dados
- [ ] Auditoria manual das 80 fotos contra os lugares dos casos, e das pistas. O simulador não detecta resposta errada.
- [ ] `scripts/validate_content.py` passou no CI.

### Compra do café
- [ ] Produto `br.com.quemsoueu.adivinha.apoio.cafe2` (consumível) criado e com preço na App Store Connect. Se for novo, ele é enviado junto com esta versão.

### Versão e CI
- [ ] `iosApp/project.yml:42` com 1.5.0. Build vem do `run_number` do CI. O `CURRENT_PROJECT_VERSION` 45 do projeto fica como está.
- [ ] `.github/workflows/app-store-review.yml:18` ainda tem default `"1.4.2"`. Trocar para 1.5.0 antes de submeter. Os workflows ficaram fora desta alteração.
- [ ] `scripts/trigger_xcode_cloud_build.py:23` ainda tem `BUILD_NUMBER = "42"`. Essa lógica de build foi deixada como está, então o caminho opcional do Xcode Cloud ainda precisa de ajuste.
- [ ] Confirmar se a 1.4.2 (`fe2231c`) chegou ao TestFlight. Se não chegou, a 1.5.0 a substitui.
- [ ] GitHub Actions liberado (cobrança regularizada), porque o CI e o TestFlight dependem disso.
- [ ] Novidades com no máximo 4000 caracteres (atual: 846).
