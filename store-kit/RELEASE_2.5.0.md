# Quem Sou Eu? 2.5.0: notas de lançamento

Versão: 2.5.0 (`MARKETING_VERSION` em `iosApp/project.yml`, já no commit base `e850c71`). O build segue o número gerado pelo CI.
Branch: `release/2.5.0`. Este arquivo não foi commitado.
Plano e riscos: `docs/roadmap-2.5.0/PLANO_2.5.0.md`. Ficha da loja: `docs/roadmap-2.4.0/LOJA.md` (atualizar com este texto antes de enviar).

## (a) O que há de novo (App Store, pt-BR)

Limite da App Store: 4000 caracteres. O texto abaixo tem menos que isso (conferir com `wc -m` ao copiar).

```text
Filmes e Marcas: dois jogos novos.

Filmes
Adivinhe o filme pelas pistas em emoji. São 150 filmes em três níveis de dificuldade.

Marcas
Descubra a marca pelas pistas escritas. São 100 marcas de bancos, carros, comida, esporte, mídia, moda, tecnologia e varejo.

Ajuda corrigida
O texto de ajuda não fala mais em modo de grupo na Forca. A Forca Brasileira é jogada sozinha, letra por letra.

Impostor: tempo da discussão
Escolha o tempo da discussão antes da votação: 1, 2 ou 5 minutos. O padrão continua sendo 5 minutos.

Progresso
Filmes e Marcas contam para as missões e conquistas.

Tudo funciona offline: sem conta, sem rede e sem rastreamento. Seus dados ficam no seu aparelho.

Obrigado por jogar! Sua opinião ajuda a melhorar o Quem Sou Eu?
```

## (b) Antes de enviar: confirmar no iPhone (build de TestFlight)

O texto acima descreve o que o plano prevê. Cada parágrafo só vai para a loja se o build mostrar aquilo:

- **Filmes e Marcas**: a rodada inteira funciona, com pistas, opções e resultado. Checklist completo em `PLANO_2.5.0.md`.
- **Marcas**: o texto diz "pistas escritas". Se alguma tela mostrar logotipo, reescreva.
- **Auditoria humana**: os CSVs em `docs/roadmap-2.3.0/revisao-humana/` estão sem nenhum item marcado. Filmes e Marcas precisam de revisão antes de a loja anunciar 150 e 100 itens. O texto não diz que a curadoria foi humana, e não deve dizer enquanto não for.
- **Tempo da discussão**: o seletor já está no lobby do passa o celular, com 1, 2 e 5 minutos (`SpyPassPlayGame.discussionChoices`, padrão 300 s). Se as opções mudarem, ajuste o parágrafo. Se o seletor sair do build, apague o parágrafo.
- **Progresso**: só fica se as missões e conquistas de Filmes e Marcas contarem no build (`ProgressHub.record` chamado pelo modo). Senão, apague o parágrafo.
- **Ajuda**: no worktree (ainda não commitado), a frase de grupo saiu de `GameHelpView` (`GameViews.swift`) e a Forca ganhou "Só para um jogador.". Confirme no build. Confira também a ficha `LOJA.md`, seção 8, que ainda marca a Forca em grupo como pendência.
- **Versões anteriores**: se a 2.4.0 não foi publicada, este texto não cobre o que é dela (apoio, relatos de resposta errada, narrador, progresso em cinco abas, primeira abertura). Confirme o histórico e acrescente o que faltar.
- **Privacidade**: o texto não muda se o Impostor não gravar nomes nem tempo escolhido. Confirme antes de manter `PRIVACIDADE.md` como está.
- **Nada prometido além do build**: não falar em Forca em grupo, em logotipos, em IA nova nem em métricas. As métricas vêm da App Store Connect; o app não rastreia.

## (c) Checklist de 6 prints (sugestão)

Prints do build final, pelo workflow `ios-screenshots.yml` (execução manual). Os nomes são os passos dos testes em `iosApp/UITests/`.

| # | Arquivo (passo) | Legenda sugerida | Origem |
|---|---|---|---|
| 1 | `filmes-02-pergunta` | Filmes: adivinhe pelas pistas em emoji | `MoviesBrandsScreenshots` (novo) |
| 2 | `filmes-04-resposta` | Filmes: 150 títulos em três níveis | `MoviesBrandsScreenshots` (novo) |
| 3 | `marcas-02-pergunta` | Marcas: descubra pelas pistas escritas | `MoviesBrandsScreenshots` (novo) |
| 4 | `marcas-04-resposta` | Marcas: 100 marcas em 8 categorias | `MoviesBrandsScreenshots` (novo) |
| 5 | `filmes-01-jogar` | Jogar: Filmes e Marcas na lista de modos | `MoviesBrandsScreenshots` (novo) |
| 6 | `passplay-01-lobby` | Impostor: escolha o tempo da discussão | `NewModesScreenshots` (passo existente; o lobby já mostra o seletor de tempo) |

- **Bloqueio a decidir antes de subir os prints 3 e 4**: as opções de Marcas são nomes de marcas de terceiros, e eles aparecem nas capturas. O checklist da 2.4.0 proíbe marca de terceiros em tela. Ou se aceita o risco de direitos sobre marca (confirmar com quem decide), ou se tira esses prints e se usa só a tela de Filmes e de Jogar. O print `filmes-04-resposta` mostra o título revelado; avaliar o mesmo ponto.
- Se um passo virar `debug-…` no xcresult, a captura não aconteceu. Troque por outra da lista.
- Nenhum print usa imagem de `prints/` (são referências, não podem ser enviadas).
- Confira o tamanho aceito para o slot de iPhone no App Store Connect antes de exportar.

## (d) Vídeo de prévia

Não há roteiro de prévia para a 2.5.0. O roteiro de 2.4.0 está em `docs/roadmap-2.4.0/LOJA.md`, seção 5, e mostra telas de versões anteriores. Os vídeos do CI (`filmes.mp4` e `marcas.mp4`, artefatos `filmes-marcas-videos`) servem para conferir a rodada, não como prévia.

## (e) Privacidade e política

- Sem mudança prevista. Ver `docs/roadmap-2.4.0/PRIVACIDADE.md`.
- Se a política publicada na 2.4.0 já estiver no ar, não é preciso trocar a URL nesta versão.
