# Benchmark 1.4.0: catálogo novo e motor

Simulador: `scripts/simulate_motor.py` (espelho numpy do motor; com o preset 1.3.1 e o catálogo do commit 88f1bba reproduz o BENCHMARK-1.3.1). Todos os pares personagem-categoria, sementes 42, 43 e 44.

## Catálogo

2.424 pessoas e animais (879 na 1.3.1): 1.545 novos, 102 deles animais. As respostas dos novos (exceto Futebol, que vem do Wikidata) foram conferidas pessoa por pessoa em `docs/content/waves/v140/curado/`. A primeira versão da onda foi descartada: só o papel principal de cada pessoa tinha sido verificado, e a auditoria por amostra achou erros em boa parte das respostas, além de nomes impróprios. **O simulador não detecta respostas erradas**, porque joga contra os próprios dados. Para uma nova onda, auditar antes de medir.

Correções em quem já estava no jogo: campeões da Copa de 2026 e quatro anos de nascimento.

## Motor (`GuessPolicy`)

| constante | 1.3.1 | 1.4.0 |
|---|---:|---:|
| `confidenceThreshold` | 0,55 | 0,60 |
| `extensionConfidence` | 0,50 | 0,35 |
| `likelihoodFloor` | 0,18 | 0,14 |

`maximumRejectedGuesses` segue em 8. Subir para 16 melhora o "acerto final" só porque dá mais chances ao jogo, e foi descartado.

## Portão

| critério | 1.3.1 | 1.4.0 | limite | resultado |
|---|---:|---:|---|---|
| acerto final com 10% de erros | 97,69% | 96,83% | ≥ 96,69% | passa |
| primeiro palpite ideal | 99,6% | 98,53% | ≥ 98% | passa |
| perguntas médias, ideal | 9,09 | 9,99 | ≤ 9,59 | **não passa** |

O critério de perguntas foi aceito fora do limite: o catálogo é 2,8 vezes maior, e 10 está na meta de 10 a 12 definida para esta versão. Com uma resposta errada, o primeiro palpite acerta 90,35% (1.3.1: 90,2%).
