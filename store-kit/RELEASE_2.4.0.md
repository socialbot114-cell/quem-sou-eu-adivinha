# Quem Sou Eu? 2.4.0: notas de lançamento

Versão: 2.4.0 (`MARKETING_VERSION` em `iosApp/project.yml`, ainda sem commit). O build segue o `run_number` do CI.
Branch: `release/2.4.0`. Este arquivo não foi commitado.
Ficha completa (título, subtítulo, palavras-chave, descrição, prints e vídeo): `docs/roadmap-2.4.0/LOJA.md`.
Privacidade e migração de domínio: `docs/roadmap-2.4.0/PRIVACIDADE.md` e `site/privacidade/index.html`.
Widget "Palavra do dia": só plano (`docs/roadmap-2.4.0/WIDGET.md`). Não entra nesta versão.

## (a) O que há de novo (App Store, pt-BR)

Limite da App Store: 4000 caracteres. O texto abaixo tem bem menos que isso.

```text
Apoio opcional, relatos de resposta errada e mais capricho nos jogos.

Apoie o jogo
Um botão opcional para pagar um café, em compra única pela App Store. Não libera nada no jogo.

Relatar resposta errada
Achou uma resposta estranha? Registre o relato. Ele fica no seu aparelho e só sai se você exportar, em Ajustes.

Narrador com tom e IA no aparelho
Escolha o tom do narrador: Calmo, Zoeiro ou Sério. Em aparelhos com Apple Intelligence, as falas são geradas no próprio aparelho. Sem IA, o jogo usa frases prontas.

Progresso
Cinco abas: Estatísticas, Conquistas, Mapa, Missões e Revisão dos erros.

Desafio do dia e lembrete
Uma palavra nova por dia na Forca Brasileira, com lembrete diário local no horário que você escolher.

Primeira abertura
Um onboarding curto mostra como jogar. Você pode pular e ir direto para o jogo.

Acessibilidade
Ordem de leitura do VoiceOver revisada e animações que respeitam Reduzir Movimento.

Tudo funciona offline: sem conta, sem rede e sem rastreamento. Seus dados ficam no seu aparelho.

Obrigado por jogar! Sua opinião ajuda a melhorar o Quem Sou Eu?
```

## (b) Antes de enviar: confirmar no iPhone (build de TestFlight)

O texto acima descreve o que o código prevê. Confirme cada item com o build antes de subir:

- Produto `br.com.quemsoueu.adivinha.apoio.cafe2` criado e aprovado na App Store Connect. Sem ele o botão não aparece. Se não estiver pronto, remova o parágrafo "Apoie o jogo" deste texto e da descrição em `LOJA.md`.
- O botão de apoio aparece em Perfil (`ProfileView`, em `iosApp/Sources/Views/GameViews.swift`) e a compra de teste conclui.
- "Relatar resposta errada" registra o relato e a exportação em Ajustes abre a folha de compartilhamento (com nenhum relato, o botão fica desabilitado).
- Abas Mapa e Revisão dos erros têm conteúdo real (QA itens 15 e 17 de `docs/roadmap-2.3.0/QA_2.3.0.md`). Se estiverem vazias, tire "Mapa" e "Revisão dos erros" da lista de abas.
- A frase de acessibilidade continua verdadeira. A auditoria `docs/roadmap-2.3.0/AUDITORIA_A11Y.md` tem pendências abertas (Dynamic Type no Impostor, marcas só por cor). Há trabalho não commitado em `iosApp/Sources` (Ajustes > Leitura com alto contraste, espaçamento e fonte de leitura; `DSContrast`; `DSAccessibleMark`) que pode fechar parte delas. Só amplie a frase depois de testar esse trabalho e de ele entrar no commit.
- Não há menção a modo em grupo da Forca. O código não tem esse modo (ver `LOJA.md`, seção 8).
- Ranking local (`RankingStore`, `LocalRankingView`): arquivo novo não commitado. Não está no texto. Se entrar na versão, acrescente "Ranking só no aparelho" às novidades.
- Se a 2.3.0 nunca foi publicada, este texto também cobre o que é dela (narrador, progresso, primeira abertura). Confirme o histórico antes de enviar.

## (c) Checklist de 6 prints

Prints do build final, pelo workflow `ios-screenshots.yml` (execução manual). Os nomes de arquivo são os passos dos testes em `iosApp/UITests/`.

| # | Arquivo (passo) | Legenda sobreposta | Origem |
|---|---|---|---|
| 1 | `01-home` | Sem conta. Sem anúncios. Offline. | `NewModesScreenshots` |
| 2 | `quem-sou-eu-jogo-artistas-brasileiros` | Quem Sou Eu?: 14 categorias | `QuemSouEuScreenshots` |
| 3 | `06b-spy-interrogation` | Quem é o Impostor?: converse e desconfie | `NewModesScreenshots` |
| 4 | `flags-02-rodada-1` | Qual bandeira?: reconheça o país | `NewModesScreenshots` |
| 5 | `hangman-04-letra-e` | Forca Brasileira: letra por letra | `NewModesScreenshots` |
| 6 | `09-geo-clues` | Onde Estou?: pistas e acusação | `NewModesScreenshots` |

- Se um passo virar `debug-…` no xcresult, a captura não aconteceu. Troque por outra da lista.
- Nenhum print usa imagem de `prints/` (são referências, não podem ser enviadas).
- Nenhuma tela mostra marca de terceiros.
- Confira o tamanho aceito para o slot de iPhone no App Store Connect antes de exportar.

## (d) Vídeo de prévia de 25 s

Roteiro cena a cena em `docs/roadmap-2.4.0/LOJA.md`, seção 5. Gravar do build final. Sem narração: legendas na tela.

## (e) URL da política de privacidade

- Publique `site/privacidade/index.html` (com `[EMAIL_DE_CONTATO]` substituído) e confirme que abre em HTTPS.
- Só depois, troque a Privacy Policy URL em App Store Connect > App Information. O passo a passo está em `docs/roadmap-2.4.0/PRIVACIDADE.md`, seções 3 e 4.
- A compra de domínio é decisão do dono. Esta versão funciona com a URL que já existe.

## (f) Fora desta versão

- Widget "Palavra do dia": plano em `docs/roadmap-2.4.0/WIDGET.md`. Não citar no texto de novidades enquanto não estiver no build.
- Deep link `quemsoueu://`: não existe no app ainda.
