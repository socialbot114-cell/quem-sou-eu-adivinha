# Quem Sou Eu? 2.2.0: notas de lançamento

Versão: 2.2.0 (`MARKETING_VERSION` em `iosApp/project.yml`). O build segue o `run_number` do CI.
Branch: `release/2.2.0`. Este arquivo não foi commitado.
Escopo de jogos: `docs/roadmap-2.2.0/ROADMAP.md`, seção 1. Qual bandeira? só solo; Forca Brasileira solo e passa o celular.

## (a) O que há de novo (App Store, pt-BR)

Limite da App Store: 4000 caracteres. Este texto tem 932 caracteres.

```text
Dois jogos novos na Início e melhorias no Impostor e no Onde Estou?

Qual bandeira?
Reconheça o país pela bandeira, entre quatro opções. Partida solo de 10 rodadas, com 120 países em três níveis de dificuldade. Dicas e a primeira letra ajudam, mas custam pontos, e cada erro também.

Forca Brasileira
Adivinhe a palavra letra por letra antes que a forca caia. São 650 palavras em 10 categorias. Jogue sozinho ou passe o celular para o grupo. Acentos contam como a letra base: tocar C revela o Ç.

Palavra do dia
Um desafio novo por dia, igual para todo mundo que tem esta versão. Funciona sem internet e sem conta.

Quem é o Impostor?
Conversa digitada, marcas de suspeita, defesas e bots mais criativos.

Onde Estou?
Acusação em três etapas e barra de baixo corrigida, com o caso sempre à vista.

Tudo funciona offline: sem conta, sem rede, nada sai do seu aparelho.

Obrigado por jogar! Sua opinião ajuda a melhorar o Quem Sou Eu?
```

## (b) Subtítulo e palavras-chave

- Subtítulo (até 30 caracteres, limite da App Store): `Bandeiras, forca e impostor` (27 caracteres)
- Palavras-chave (até 100 caracteres, separadas por vírgula, sem espaço depois da vírgula): `países,geografia,palavras,palavra do dia,detetive,onde estou,offline,trivia,espião,cidades,geo` (94 caracteres)

As palavras-chave não repetem palavras do nome nem do subtítulo ("quem", "sou", "eu", "adivinha", "bandeiras", "forca", "impostor"), para não gastar o limite com o que a App Store já indexa.

## (c) Seis capturas recomendadas

As capturas vêm do workflow `ios-screenshots.yml`. Os nomes dos arquivos são os passos dos roteiros em `iosApp/UITests/NewModesScreenshots.swift`. A pasta `01-home` sai do artifact principal `quem-sou-eu-ios-screenshots-iphone`; as demais saem de `novos-modos-capturas/<teste>/`.

| # | Arquivo (passo) | Legenda | Origem |
|---|---|---|---|
| 1 | `01-home` | Dois jogos novos na Início | artifact principal |
| 2 | `flags-02-rodada-1` | Qual bandeira? Reconheça o país pela bandeira | `testCaptureFlagsMode` |
| 3 | `hangman-02-palavra` | Forca Brasileira: adivinhe letra por letra | `testCaptureHangmanMode` |
| 4 | `hangman-04-letra-e` | Acentos contam como a letra base | `testCaptureHangmanMode` |
| 5 | `06b-spy-interrogation` | Quem é o Impostor?: responda ao interrogatório | `testCaptureSpyMode` |
| 6 | `09-geo-clues` | Onde Estou?: revele pistas e descubra o lugar | `testCaptureGeoMode` |

Antes de enviar:
- Conferir que o número de países (120) e de palavras (650) bate com o build depois da auditoria humana (`ROADMAP.md`, seção 5).
- As melhorias do Impostor e do Onde Estou? estão descritas a partir do commit `c7e5197` (2.1.0). Confirmar com a lista real de mudanças da 2.2.0.
- Se a captura `06b-spy-interrogation` não existir no artifact, o roteiro não chegou ao interrogatório: usar outra captura do Impostor (`05-spy-clues` ou `06d-spy-result`).
