# Quem Sou Eu? 2.3.0: notas de lançamento

Versão: 2.3.0 (`MARKETING_VERSION` em `iosApp/project.yml`). O build segue o `run_number` do CI.
Branch: `release/2.3.0`. Este arquivo não foi commitado.
Escopo: `docs/roadmap-2.3.0/PLANO_2.3.0.md` (frentes IA, progresso, UX e acessibilidade, produto). Testes manuais: `docs/roadmap-2.3.0/QA_2.3.0.md`.
Gerar as notas com `python3 -I scripts/release_notes.py 2.3.0` (lê o bloco da seção (a) abaixo e o git log desde `main`).

## (a) O que há de novo (App Store, pt-BR)

Limite da App Store: 4000 caracteres. O texto abaixo tem menos que isso; `scripts/release_notes.py` confere.

```text
Um narrador com personalidade, um painel de progresso e ajustes que são seus.

Narrador com tom
Escolha como o narrador fala nos jogos: Calmo, Zoeiro ou Sério. Em aparelhos com Apple Intelligence, as falas são geradas no próprio aparelho. Sem IA, o jogo usa frases prontas e segue normalmente.

Progresso
Uma tela nova com cinco abas: Estatísticas, Conquistas, Mapa, Missões e Revisão. Veja o que você já acertou, desbloqueie conquistas e revise os erros para aprender com eles.

Ajustes
Ligue ou desligue a IA no aparelho, escolha o tom do narrador, ative a vibração e o lembrete diário no horário que você preferir.

Primeira abertura
Um onboarding curto mostra como jogar. Se preferir, pule e vá direto para a Início.

Acessibilidade
Ordem de leitura do VoiceOver revisada e animações que respeitam a opção Reduzir Movimento.

Tudo continua offline: sem conta, sem rede e sem rastreamento. Seus dados ficam no seu aparelho.

Obrigado por jogar! Sua opinião ajuda a melhorar o Quem Sou Eu?
```

## (b) Antes de enviar: confirmar no iPhone

As frases acima descrevem o que o plano prevê para 2.3.0. Antes de subir o texto, confirme cada uma com o build de TestFlight:

- Mapa e Revisão fazem o que o texto diz (QA itens 15 e 17). Se a aba ainda for só estrutura, tire a frase da loja.
- A IA aparece só como "Usar IA no aparelho" e o requisito de Apple Intelligence está correto para iOS 26 (QA itens 8 e 9).
- As abas do Progresso têm estes nomes exatos, com acento (QA item 6).
- O lembrete diário pede permissão de notificação e o horário escolhido é respeitado (QA item 12).

## (c) Checklist de 10 prints

Os prints vêm do workflow `ios-screenshots.yml` (execução manual). Cada captura tem o nome do passo do roteiro, que também vira o nome do anexo exportado do xcresult.

| # | Passo (nome da captura) | Legenda | Origem |
|---|---|---|---|
| 1 | `onboarding-01-primeira-tela` | Um onboarding curto mostra como jogar | `ProgressSettingsUITests/testOnboardingAppearsOnFirstLaunchAndCanBeSkipped` |
| 2 | `onboarding-02-segunda-tela` | Escolha a categoria e comece | mesmo teste |
| 3 | `01-home` | Início com os jogos | `NewModesScreenshots/testCaptureHomeCategoriesClassicAndProfile` |
| 4 | `ajustes-01-tela` | Ajustes: IA, tom do narrador e lembrete | `ProgressSettingsUITests/testSettingsOpensAndTogglesAI` |
| 5 | `progresso-01-estatisticas` | Progresso: Estatísticas | `ProgressSettingsUITests/testProgressWalksFiveTabsWithCaptures` |
| 6 | `progresso-02-conquistas` | Progresso: Conquistas | mesmo teste |
| 7 | `progresso-03-mapa` | Progresso: Mapa | mesmo teste |
| 8 | `progresso-04-missoes` | Progresso: Missões | mesmo teste |
| 9 | `progresso-05-revisao` | Progresso: Revisão dos erros | mesmo teste |
| 10 | `flags-02-rodada-1` | Qual bandeira?: reconheça o país pela bandeira | `NewModesScreenshots/testCaptureFlagsMode` |

Antes de enviar:
- Se algum passo virar `debug-…` no xcresult, a captura não aconteceu: troque por outra da lista ou refaça o print no iPhone.
- Os prints 7 (Mapa) e 9 (Revisão) dependem do conteúdo final das abas. Se estiverem vazias, não use.
- Confira no App Store Connect o tamanho de tela exigido para este build antes de exportar os prints.
