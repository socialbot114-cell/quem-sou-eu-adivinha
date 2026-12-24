# Ficha da loja: Quem Sou Eu? Adivinha (2.4.0)

Status: rascunho para revisão. Nada foi enviado à App Store Connect.
Data: 2026-12-24.
App: id `6810873964`, categoria Games / Trivia, PT-BR, gratuito.
Base: `store-kit/RELEASE_2.3.0.md`, `store-kit/RELEASE_2.2.0.md`, `docs/APP_STORE.md`, `docs/APP_STORE_SUBMISSION.md` e o código em `iosApp/Sources` (cada afirmação da descrição foi conferida no código; ver a seção 8).
Texto original: nenhum texto de concorrente foi consultado ou copiado.

## 1. Título, subtítulo e palavras-chave

| Campo | Proposta | Caracteres | Limite |
|---|---|---|---|
| Título | `Quem Sou Eu? Adivinha` | 21 | 30 |
| Subtítulo | `Pistas, impostor e bandeiras` | 28 | 30 |
| Palavras-chave | `forca,personalidades,palavra do dia,países,geografia,cidades,onde estou,detetive,offline,espião` | 95 | 100 |

Decisões:
- Título: manter o nome atual. Trocar o nome perde a continuidade de busca e de avaliações.
- Subtítulo alternativo, se o foco for a Forca: `Pistas, forca e bandeiras` (25).
- Palavras-chave: nenhuma palavra repete o título nem o subtítulo (`quem`, `sou`, `eu`, `adivinha`, `pistas`, `impostor`, `bandeiras`). Não há marca de terceiros. Sem espaço depois da vírgula.

## 2. Descrição (texto para colar, até 4000 caracteres)

```text
Pense em alguém conhecido e deixe o Quem Sou Eu? Adivinha tentar descobrir quem é.

O jogo faz perguntas simples, combina suas respostas e apresenta o palpite mais provável. Errou uma resposta? Desfaça a última e corrija na hora.

PRIVACIDADE TOTAL E FUNCIONA OFFLINE
• Não precisa de internet para jogar.
• Sem conta, sem cadastro e sem login.
• Sem anúncios, sem rastreamento e sem coleta de dados.
• Seu progresso fica salvo só no seu aparelho.
• A narração com IA, se você ligar, roda no próprio aparelho (Apple Intelligence, em iPhones compatíveis). Sem IA, o jogo usa frases prontas.

CINCO JOGOS NO MESMO APP
• Quem Sou Eu?: escolha uma das 14 categorias ou o modo livre. Responda Sim, Provavelmente, Não sei, Acho que não ou Não.
• Quem é o Impostor?: um jogo de conversa e dedução. Converse, desconfie, faça sua defesa e vote. Dá para jogar com o celular passando de mão em mão.
• Onde Estou?: investigue um lugar com pistas, perguntas e um caderno de anotações. Quando tiver certeza, faça a acusação. As fotos mostram os créditos no próprio app.
• Qual bandeira?: reconheça o país pela bandeira, entre quatro opções. São 10 rodadas e 120 países em três níveis de dificuldade.
• Forca Brasileira: adivinhe a palavra letra por letra antes que a forca caia. São 650 palavras em 10 categorias. Dicas e letras reveladas custam pontos.

DESAFIO DO DIA
A Início traz o Desafio do dia: uma palavra da Forca Brasileira, igual para todo mundo que usa esta versão. Quem quiser liga o lembrete diário no horário escolhido. O lembrete é local, sem servidor.

ACESSIBILIDADE
Os jogos têm rótulos para VoiceOver. A figura da forca é lida como texto (por exemplo, "3 erros de 6"). As animações respeitam a opção Reduzir Movimento.

APOIE O JOGO (OPCIONAL)
Se você gosta do jogo, pode pagar um café pelo botão de apoio. É uma compra única, feita pela App Store. Ela não libera nada no jogo e não muda nada para quem não compra.

SEUS DADOS
Se encontrar uma resposta errada, você pode registrá-la. O relato fica no seu aparelho e só sai se você escolher exportar, em Ajustes.

Obrigado por jogar! Sua opinião ajuda a melhorar o Quem Sou Eu?
```

## 3. O que há de novo (2.4.0, texto para colar, até 4000 caracteres)

Mesmo texto de `store-kit/RELEASE_2.4.0.md`, seção (a).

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

## 4. Roteiro de 6 prints

Os prints saem do build final (não de mockup), pelo workflow `ios-screenshots.yml`, com os nomes de passo dos testes de `iosApp/UITests/`. Cada legenda é texto sobreposto na imagem, com no máximo 40 caracteres.

| # | Arquivo (passo do teste) | Tela | Legenda sobreposta |
|---|---|---|---|
| 1 | `01-home` (`NewModesScreenshots`) | Início com o cartão Desafio do dia e os modos | Sem conta. Sem anúncios. Offline. |
| 2 | `quem-sou-eu-jogo-artistas-brasileiros` (`QuemSouEuScreenshots`) | Pergunta do Quem Sou Eu? com a barra de progresso | Quem Sou Eu?: 14 categorias |
| 3 | `06b-spy-interrogation` (`NewModesScreenshots`) | Interrogatório do Impostor | Quem é o Impostor?: converse e desconfie |
| 4 | `flags-02-rodada-1` (`NewModesScreenshots`) | Rodada de Qual bandeira? com 4 opções | Qual bandeira?: reconheça o país |
| 5 | `hangman-04-letra-e` (`NewModesScreenshots`) | Forca com letras e acento revelado | Forca Brasileira: letra por letra |
| 6 | `09-geo-clues` (`NewModesScreenshots`) | Onde Estou? com pistas | Onde Estou?: pistas e acusação |

Antes de enviar:
- Se um passo virar `debug-…` no xcresult, a captura não aconteceu. Troque por outra da lista.
- Os prints 1 e 2 precisam mostrar as telas reais. Não use imagem de referência da pasta `prints/`.
- Nenhuma tela deve exibir logo ou marca de terceiros.
- Confira no App Store Connect o tamanho aceito para o slot de iPhone antes de exportar.

## 5. Vídeo de prévia de 25 s (cena a cena)

Formato: vertical, gravado do app real em iPhone (ou Simulator com o build final). Sem narração: a prévia toca sem som por padrão, então cada cena tem legenda na tela. Som de fundo: trilha original ou de licença livre com crédito registrado; nada de música de terceiros nem marca no vídeo.

| Tempo | Cena | Na tela | Legenda | Som |
|---|---|---|---|---|
| 0:00–0:02 | Abertura | Mascote e logo sobre fundo escuro | Pense em alguém. O app descobre. | Batida curta |
| 0:02–0:06 | Quem Sou Eu? | Toques rápidos em Sim, Provavelmente e Não sei, com a barra de progresso andando | Responda do seu jeito | Clique suave a cada toque |
| 0:06–0:09 | Palpite | Cartão do palpite com o nome, depois toque em Acertei | Ele acerta, ou pede mais pistas | Acorde curto |
| 0:09–0:12 | Início | Rolagem até o cartão Desafio do dia, toque, abre a Forca | Um desafio novo por dia | Transição |
| 0:12–0:15 | Forca Brasileira | Letras tocadas, uma peça da forca aparece, letra com acento revelada | Letra por letra. Acento conta. | Tecla |
| 0:15–0:18 | Qual bandeira? | Bandeira em destaque, toque na opção certa, pontos sobem | Qual bandeira? 120 países | Acerto |
| 0:18–0:21 | Quem é o Impostor? | Balão de conversa, toque em votar | Converse e desconfie | Som de mensagem |
| 0:21–0:23 | Onde Estou? | Pista aberta no caderno, toque em Acusar | Pistas, perguntas e acusação | Pulso |
| 0:23–0:25 | Encerramento | Tela final: nome do app e três linhas | Sem conta. Sem anúncios. Offline. Grátis. | Acorde final |

Regras:
- As cenas 2 e 4 devem existir no build final. Se a barra de progresso ou o cartão mudar, regrave a cena antes de montar.
- Os 25 s ficam dentro do limite de 15 a 30 s de prévia da App Store.
- Confira no App Store Connect as dimensões aceitas para a prévia de iPhone antes de exportar.

## 6. Desafio do dia

Hoje o cartão "Desafio do dia" da Início abre a Forca do dia. A palavra vem do dia de Brasília (America/Sao_Paulo) e é a mesma para todos que têm a mesma versão e o mesmo banco. Funciona sem internet e sem conta. O lembrete diário é opcional e local.

## 7. Acessibilidade: o que dá para afirmar

Pode afirmar (verificado no código e em `docs/roadmap-2.3.0/AUDITORIA_A11Y.md`):
- Rótulos de VoiceOver nos jogos. Ícones decorativos ficam ocultos.
- A figura da forca fica oculta do VoiceOver, e o texto "N erros de 6" é lido.
- Animação da forca respeita Reduzir Movimento.

Não afirmar ainda: "totalmente acessível" ou "suporte completo a Dynamic Type". A auditoria registra pendências abertas:
- Títulos de resultado do Impostor com tamanho fixo (26 a 32 pt), que não escalam com Dynamic Type.
- Acerto e erro marcados só por cor na Forca, no Impostor e em Qual bandeira?.

Se essas pendências forem corrigidas antes da 2.4.0, a frase pode ser ampliada.

Atenção: há trabalho não commitado em `iosApp/Sources` que mexe nisso (Ajustes > Leitura com alto contraste, espaçamento entre letras, entrelinha e fonte de leitura; `DSContrast.swift`, `DSAccessibleMark.swift`, `SpyGameView.swift`). Ele não está no commit de `release/2.4.0` e pode mudar. Reconfirme esta seção antes de publicar. Se a seção Leitura entrar na versão, dá para citá-la na descrição depois de testada.

## 8. Pendências antes de enviar (encontradas na conferência)

1. Forca em grupo: o `store-kit/RELEASE_2.2.0.md` diz "passa o celular para o grupo". Não encontrei esse modo no código da Forca. Por isso o texto diz apenas que a Forca é de letra por letra, sem modo em grupo. Se o modo existir no build, dá para acrescentar.
2. Filmes e marcas: `SubGameKind` tem `movies` e `brands`, e existem `filmes.json` (150 itens) e `logos.json` (100 itens). Não encontrei tela desses modos no Início, então a ficha não os cita. `logos.json` são logos de terceiros e não entram na loja.
3. Botão de apoio: o cartão depende do produto `br.com.quemsoueu.adivinha.apoio.cafe2` na App Store Connect. Sem o produto aprovado, o botão não aparece, e o texto "Apoie o jogo" ficaria falso. Se o produto não for criado a tempo, remova os dois trechos (descrição e 2.4.0).
4. Mapa e Revisão: as abas existem no código, mas o `store-kit/RELEASE_2.3.0.md` pede confirmação no TestFlight (QA itens 15 e 17). Se estiverem vazias, tire a frase "Mapa e Revisão dos erros" do texto de novidades.
5. Histórico de versões: a branch `release/2.4.0` não tem commit próprio além do 2.3.0. A mudança para `MARKETING_VERSION` 2.4.0 em `iosApp/project.yml` ainda não foi commitada. Se a 2.3.0 nunca foi publicada, o texto de novidades já cobre também as novidades da 2.3.0 (narrador, progresso, primeira abertura).
6. Número de personagens: a descrição não cita quantidade de personagens. Se quiser citar, confirme o número no build final.
7. Política de privacidade: a URL atual no App Store Connect aponta para o site antigo. Troque só depois de publicar a página nova (ver `docs/roadmap-2.4.0/PRIVACIDADE.md`).
8. Ranking local (`iosApp/Sources/Product/RankingStore.swift` e `LocalRankingView.swift`): apareceu como arquivo novo, ainda não commitado, durante a revisão. Não está na ficha nem no texto de novidades. Se entrar na versão, dá para citar "ranking só no aparelho" (a política já prevê isso).
9. Apple Intelligence exige iOS 26 ou posterior. O projeto tem deployment target iOS 17.0. O texto diz "em aparelhos com Apple Intelligence", sem prometer versão, e o jogo funciona sem IA.

## 9. Conferência de cada afirmação da descrição

| Afirmação | Onde foi conferido |
|---|---|
| 14 categorias e modo livre | `iosApp/Sources/Models/Models.swift` (14 casos, mais `Todos`) |
| Sim, Provavelmente, Não sei, Acho que não, Não | Strings de resposta em `iosApp/Sources` |
| Desfazer a última resposta | String "Desfazer" em `iosApp/Sources` |
| Impostor com conversa, defesa, votação e passar o celular | `iosApp/Sources/Spy/` (SpyGameView, SpyPassPlay) |
| Onde Estou? com pistas, perguntas, caderno e acusação | `iosApp/Sources/Geo/GeoGameView.swift` ("Caderno", "Acusar") |
| Fotos com créditos no app | `iosApp/Sources/Geo/GeoPhotoCreditsView.swift` |
| Qual bandeira?: 10 rodadas, 4 opções, 120 países em 3 níveis | `FlagsEngine.roundCount = 10`; `bandeiras.json` com 120 itens e níveis 1 a 3 |
| Forca: 650 palavras, 10 categorias, dicas e letra revelada com custo | `forca.json` (650 itens, 10 categorias); `HangmanEngine.revealCost` |
| Desafio do dia no fuso de Brasília | `SubGameScoring.dailyIndex` (America/Sao_Paulo) |
| Lembrete local, opcional | `iosApp/Sources/Settings/DailyReminder.swift` |
| Relatos ficam no aparelho e saem só por exportação | `AnswerReportStore.swift`; `SettingsView.swift` ("Exportar relatos") |
| IA no aparelho, sem IA usa frases prontas | `GameAIEngine.swift` (FoundationModels, com fallback) |
| Sem conta, sem anúncios, sem coleta | Nenhum `URLSession` em `iosApp/Sources`; `PrivacyInfo.xcprivacy` sem tipos coletados; sem chaves de permissão em `Info.plist` |
