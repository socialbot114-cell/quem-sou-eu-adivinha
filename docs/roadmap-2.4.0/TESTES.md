# Testes de estresse e de acessibilidade (2.4.0)

Três conjuntos novos, todos sem alterar o motor: um de estresse em Python (CI, `ios.yml`), um de estresse em XCTest sobre o motor Swift real (`GameStressTests`) e um de acessibilidade com o texto no tamanho máximo (`AccessibilityUITests`, em `ios-screenshots.yml`).

## 1. Estresse do motor em Python

`scripts/stress_gameplay.py` joga, para uma amostra fixa de 300 personagens (semente 20260701), uma partida em cada um dos seis cenários de `scripts/evaluate_gameplay.py` (`STRESS_SCENARIOS`), na primeira categoria de cada personagem:

| Cenário | Resposta do usuário |
|---|---|
| `all_no` | "Não" em toda pergunta |
| `all_yes` | "Sim" em toda pergunta |
| `all_unknown` | "Não sei" em toda pergunta |
| `alternating` | "Sim" e "Não" em turnos (pela ordem da pergunta) |
| `contradictory` | o inverso do personagem em toda resposta informativa |
| `noise_20pct` | a resposta do personagem, invertida com 20% de chance |

Critérios, em toda partida (qualquer violação faz o script sair com código 1):

- o motor não trava: o laço termina antes de 200 passos e não há exceção;
- sempre há palpite ou fallback (sem candidatos): a partida nunca acaba em silêncio;
- nenhuma pergunta nem atributo se repete;
- a partida termina em até 30 perguntas (`MAXIMUM_QUESTION_LIMIT`).

Uso: `python3 scripts/stress_gameplay.py [--sample 300] [--seed 20260701] [--processes N] [--json saida.json]`.

Resultado desta execução (1.800 partidas, zero violações):

| Cenário | Acerto final | 1º palpite | Perguntas (média) | Perguntas (máx.) | Fallback | Travou | Repetiu | Acima de 30 | Sem palpite |
|---|---|---|---|---|---|---|---|---|---|
| all_no | 5,7% | 1,0% | 28,91 | 30 | 0 | 0 | 0 | 0 | 0 |
| all_yes | 4,3% | 0,7% | 25,93 | 30 | 0 | 0 | 0 | 0 | 0 |
| all_unknown | 7,3% | 0,3% | 29,76 | 30 | 0 | 0 | 0 | 0 | 0 |
| alternating | 6,3% | 0,7% | 29,14 | 30 | 0 | 0 | 0 | 0 | 0 |
| contradictory | 0,0% | 0,0% | 27,60 | 30 | 0 | 0 | 0 | 0 | 0 |
| noise_20pct | 76,3% | 30,7% | 22,26 | 30 | 0 | 0 | 0 | 0 | 0 |

Custo: cerca de 10 minutos de relógio em 12 núcleos (120 minutos de CPU). Em runners de CI com 3 a 4 núcleos o passo leva bem mais; por isso o passo tem `timeout-minutes: 60`.

## 2. Estresse no motor Swift (`iosApp/Tests/GameStressTests.swift`)

Três dos cenários acima (`all_no`, `all_unknown`, `alternating`), com o `GameEngine` e o `GuessPolicy` reais e o mesmo fluxo de `GameViews` (avançar, responder, rejeitar). A amostra são os seis primeiros personagens de "Futebol" e de "Artistas brasileiros", na ordem do catálogo. Roda no `xcodebuild test` do `ios.yml`, sem passo novo.

Verifica, em cada partida: o laço termina, não há pergunta nem atributo repetido, há no máximo `maximumQuestionLimit` perguntas, a partida tem palpite ou fallback, e o fallback só acontece quando não sobra candidato ativo.

## 3. Acessibilidade com o texto no tamanho máximo (`iosApp/UITests/AccessibilityUITests.swift`)

Abre o app com `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXXXL -onboarding.done.v1 YES` e percorre cinco fluxos, um teste por fluxo:

- Início (`testInicioComTextoMaximo`);
- uma rodada de Qual bandeira? (`testQualBandeiraComTextoMaximo`);
- Forca, tela inicial e partida (`testForcaComTextoMaximo`);
- Ajustes (`testAjustesComTextoMaximo`);
- Progresso, com as cinco abas (`testProgressoComTextoMaximo`).

Em cada tela tira uma captura e confere os botões principais: existem e ficam tocáveis, rolando para cima e para baixo se preciso. O resultado de cada botão vai para o log (`[AccessibilityUITests]`) e para um anexo de texto `acessibilidade-<tela>-controles`.

É tolerante, como `ProgressSettingsUITests`: um passo que não acontece anexa `debug-<passo>` com a tela daquele momento e encerra o teste sem falhar. Não há `XCTFail`, então um botão que some não quebra o build: quem lê é a pessoa, pelas capturas e pelo anexo de texto.

O `ios-screenshots.yml` (manual, `workflow_dispatch`) roda os cinco testes, grava um vídeo por teste e publica os artefatos `acessibilidade-capturas` (capturas exportadas do xcresult, uma pasta por teste) e `acessibilidade-videos`.

## 4. Paridade entre o Python e o Swift

Fonte de verdade: `iosApp/Sources/GameEngine/GameEngine.swift` (`GuessPolicy` e `GameEngine`) e o fluxo em `iosApp/Sources/Views/GameViews.swift`. O Python é um espelho escrito à mão. Não existe teste automático de paridade numérica: a CI roda o Swift só com invariantes.

Conferido linha a linha, sem execução contra o Swift (não há compilador Swift nesta máquina):

- verossimilhança com piso de 0,14, normalização com suavização de 1e-9, candidatos rejeitados zerados e divisão igual quando a soma zera;
- empates pelo índice mais antigo, margem, ganho de informação com cobertura mínima de 0,6 e ganho mínimo de 0,001, janela de empate de 0,01;
- orçamento de 14 + 3 por rejeição + até 2 "Não sei" grátis, teto de 30, e modo de extensão (confiança abaixo de 0,35 usa o teto);
- palpite antecipado com pelo menos 4 respostas, confiança de 0,60 e margem de 0,10; no máximo 8 rejeições.

Diferenças conhecidas (nenhuma muda o motor):

- `answer_from_attribute` (Python) responde pelo valor de evidência mais próximo; o helper `answer(for:)` de `GameEngineTests` usa faixas (0,875 ou mais é "Sim"). Só mudam as respostas simuladas.
- Empates de pergunta: o Swift escolhe pelo `randomIndex` (`Int.random` no app); o Python usa semente.
- `simulate_motor.py` (numpy, o avaliador que a CI roda) mantém só a primeira pergunta de cada atributo; o Swift escolhe entre todas as de mesmo ganho.
- Sem perguntas na categoria: `GameViews.advance` mostra o cartão de indisponível; o Python oferece palpite. Não ocorre com o catálogo atual.

## 5. Limitações

- Nada desta entrega foi compilado nem executado com Swift nesta máquina: `GameStressTests.swift` e `AccessibilityUITests.swift` precisam da primeira execução no CI (`ios.yml` e `ios-screenshots.yml`).
- `scripts/evaluate_gameplay.py` completo (sem os cenários de estresse) passa de 5 minutos com o catálogo atual; o que a CI usa para as métricas é `scripts/simulate_motor.py`.
