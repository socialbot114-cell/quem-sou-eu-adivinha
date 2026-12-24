# Auditoria de acessibilidade 2.3.0: Flags, Hangman, Spy, Geo e Home

Data: 2026-12-24. Branch: release/2.3.0 (worktree quem-sou-eu-apoio).

Método: leitura estática do código (grep e leitura dos arquivos). Não houve execução em simulador nem no Accessibility Inspector. Confirmar no aparelho antes de fechar a 2.3.0. Esta auditoria não editou nenhum arquivo de código.

Critérios: alvos menores que 44 pt, falta de label de VoiceOver, texto com tamanho fixo que não escala, animação sem Reduce Motion, dependência só de cor.

Arquivos lidos:
- Flags: `iosApp/Sources/Flags/FlagsGameView.swift`
- Hangman: `iosApp/Sources/Hangman/HangmanGameView.swift`, `HangmanComponents.swift`
- Spy: `iosApp/Sources/Spy/SpyGameView.swift`, `SpyPassPlayViews.swift`
- Geo: `iosApp/Sources/Geo/GeoGameView.swift`, `GeoCaseViews.swift`, `GeoInvestigationViews.swift`
- Home: `iosApp/Sources/Views/RootView.swift` (HomeView), `Views/GameViews.swift` (GameModeCard, modeEntrance), `Views/Home2/DailyChallengeCard.swift`

## Resumo por prioridade

| # | Prioridade | Área | Achado |
|---|---|---|---|
| 1 | Alta | Hangman | "Sair da partida" tem cerca de 20 pt de altura (só o texto). |
| 2 | Alta | Spy | Títulos de resultado e nome do impostor em tamanho fixo (26 a 32 pt), não escalam com Dynamic Type. |
| 3 | Média | Spy | Botão do avatar no medidor de suspeita mede 44 x 40 pt. |
| 4 | Média | Hangman | Letra acertada no teclado é marcada só por cor (lime) e sem símbolo. |
| 5 | Média | Spy | Dificuldade e modo selecionados são indicados só por preenchimento colorido. |
| 6 | Baixa | Flags | Opção eliminada é anunciada sem o nome do país. |
| 7 | Baixa | Flags | Emoji da bandeira com 72 pt fixos (decorativo, tem label). |
| 8 | Baixa | Hangman | Teclas com mínimo de 44 pt em 7 colunas somam 344 pt; em 375 pt há 343 pt úteis (estouro de 1 pt). |

## Home

- **Alvos:** sem achado. Engrenagem nova com 44 x 44 pt; "Progresso" com 48 pt; cards de modo e abas com 52 pt ou mais.
- **Label VoiceOver:** sem achado. Ícones decorativos estão ocultos e os cards têm label composto.
- **Tamanho fixo:** sem achado em `RootView.swift`; os textos usam estilos do sistema.
- **Animação:** sem achado. `modeEntrance` (GameViews.swift, `ModeEntranceModifier`) aparece direto com Reduce Motion; `DSMascotView` flutua só sem Reduce Motion.
- **Só cor:** sem achado. A aba ativa tem cápsula além da cor.

## Hangman

- **Alvo (alta):** "Sair da partida" (`HangmanGameView.swift`, função `header`) é um `Text` com `.buttonStyle(.plain)`, sem frame nem padding; a área de toque fica em torno de 20 pt de altura. Correção: `.frame(minHeight: 44)` com `.contentShape(Rectangle())`.
- **Só cor (média):** em `HangmanComponents.swift`, `HangmanKeyboard.fill` e `textColor` marcam acerto com preenchimento lime e texto escuro, sem símbolo. Erro tem riscado; acerto não. VoiceOver anuncia "existe" ou "não existe" pelo label, então a falha é visual. Correção: acrescentar check no acerto.
- **Largura das teclas (baixa):** `keyWidth` tem mínimo de 44 pt; com 7 colunas e gap de 6 pt, a linha ocupa 344 pt, mais que os 343 pt úteis em 375 pt. Correção: gap de 4 pt (linha de 332 pt) ou mínimo de 42 pt.
- **OK:** figura da forca oculta do VoiceOver, com o texto "N erros de 6" lido; teclas com label de estado; `HangmanFigure` respeita Reduce Motion; sem tamanho fixo.

## Flags

- **Alvos:** sem achado. Opções, dica e "Não sei" com 48 pt ou mais; "Sair" é item padrão da barra.
- **VoiceOver (baixa):** `optionSpoken` retorna "Opção eliminada" sem o nome (`FlagsGameView.swift`, linha 389). Correção: "Opção \(option.nome), eliminada".
- **Tamanho fixo (baixa):** `.font(.system(size: 72))` na bandeira em emoji (linha 239). Tem label e `minimumScaleFactor`; aceitável como gráfico.
- **Animação:** sem achado. Transição de estado e `FlagsOptionPressBody` respeitam Reduce Motion.
- **Só cor:** sem achado. Acerto e erro têm preenchimento, símbolo check ou xmark e texto; eliminada tem riscado e fica desabilitada.

## Spy

- **Alvo (média):** medidor de suspeita, `suspicionCell` em `SpyGameView.swift` (linha 797): `.frame(width: 44, height: 40)` no botão do avatar. Correção: altura de 44 pt.
- **Tamanho fixo (alta):** textos de conteúdo com `.font(.system(size:))` sem escala:
  - `SpyGameView.swift`: linha 1877 ("Agentes venceram!", 32 pt); linha 2495 ("IMPOSTOR", 12 pt).
  - `SpyPassPlayViews.swift`: linha 281 (nome do jogador na passagem, 32 pt); 554 e 579 (local e "Você é o impostor", 28 pt); 625 e 737 (28 pt); 841 (26 pt); 934 (32 pt); 1075 (placar, 22 pt); 700 (cronômetro, 30 pt); 604 e 605 (pílula AGENTE ou IMPOSTOR, 12 pt).
  - Correção: estilo de texto (`.title`, `.largeTitle`) ou `@ScaledMetric`.
- **Só cor (média):** seleção de dificuldade (`SpyDifficultyPicker`, `SpyGameView.swift`, linhas 2291 a 2309) e de modo (`SpyPassPlayViews.swift`, linhas 26 a 47): o escolhido muda só o preenchimento (dourado ou lime). VoiceOver lê `isSelected`, mas a marca visual é só cor. Correção: check ou borda espessa no escolhido.
- **OK:** labels cobrem avatares, campos, botões de envio e cartas; a carta de segredo tem `accessibilityAction` "Mostrar papel por 3 segundos" (`SpyPassPlayViews.swift`, linha 383), então quem não segura a carta também vê o papel; confete só sem Reduce Motion (linha 964); pulso do avatar só sem Reduce Motion; digitação parada com Reduce Motion; suspeita marcada com ícone de exclamação.

## Geo

- **Alvos:** sem achado. Linhas de caso com `minHeight: 44` (`GeoCaseViews.swift`, linha 160); botões de carimbo com 52 pt (`GeoGameView.swift`, linha 1074).
- **VoiceOver:** sem achado. Mapa decorativo oculto (`GeoGameView.swift`, linha 849); carimbo com label "Acusação correta" ou "errada" (linhas 1033 e 1034); estrelas ocultas com a contagem no label do caso (`GeoCaseViews.swift`, linhas 163 e 212); campo de busca com label (`GeoInvestigationViews.swift`, linha 398).
- **Tamanho fixo:** sem achado. Os textos usam `.system(.subheadline, design: .serif)`, que escala.
- **Animação:** sem achado. Todas as animações têm guarda de Reduce Motion (`GeoGameView.swift`, linhas 152 a 168, 460, 476, 602, 1027 e 1280 a 1284; `GeoInvestigationViews.swift`, linhas 159 e 233).
- **Só cor:** sem achado. Carimbo traz texto além da cor; estrelas diferem por forma (cheia ou vazia).

## Próximos passos sugeridos

1. Itens 1 e 2 antes da 2.3.0: alvo do "Sair da partida" e títulos de resultado do Spy.
2. Itens 3 a 5 na mesma onda, por serem correções pequenas.
3. Itens 6 a 8 podem ficar para a 2.3.1.
4. Verificar tudo no Accessibility Inspector com Dynamic Type no maior tamanho e Reduce Motion ligado.
