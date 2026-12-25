# Ideias para 2.5.0: frentes 7 e 8

Data: 2026-12-25. Base: branch `release/2.4.0` (commit `d9c802b`), lido em `iosApp/Sources`, `docs/roadmap-2.4.0/LOJA.md`, `docs/roadmap-2.4.0/PRIVACIDADE.md` e `store-kit/RELEASE_2.4.0.md`.

Status: rascunho de ideias. Nenhuma foi implementada, publicada ou priorizada.

Legenda:
- Esforço: P (uma tela ou um ajuste), M (uma função com teste), G (mudança de layout ou de processo).
- Impacto: 1 (baixo) a 5 (alto).

Já existe e não é repetido aqui: passa o celular no Impostor (3 a 8 pessoas), contra bots, compartilhar resultado do Quem Sou Eu, ranking local, Desafio do dia, relato de resposta errada, botão de apoio, "Jogar novamente" e "Próxima rodada", níveis de dificuldade, prints de 6 telas, prévia de 25 s, palavras-chave, widget, IA no aparelho e métricas da App Store Connect.

Achado da base: a Ajuda da Forca (`iosApp/Sources/Views/GameViews.swift`, perto da linha 1072) promete "de 2 a 6 jogadores", mas a Forca não tem modo de grupo no código. Trato disso no item 7.1.

## Frente 7: social e jogo em grupo presencial

| # | Ideia | Descrição | Esforço | Impacto | Risco |
|---|---|---|---|---|---|
| 7.1 | **Fechar a promessa de Forca em grupo** | A Ajuda diz que a Forca é de 2 a 6 jogadores, mas não há modo de grupo. Antes da 2.5.0, ou se tira o trecho da Ajuda e da ficha, ou se implementa o 7.2. | P (tirar) ou M (com 7.2) | 4 | Texto de ajuda e ficha falsos. A própria ficha (`LOJA.md`, seção 8) já marca isso como pendência. |
| 7.2 | **Forca em turnos, passando o celular** | Quem escreve a palavra vê a tela sozinho. Depois o grupo joga letra por vez, com a tela de "passe o celular" que o Impostor já usa. | M | 4 | A palavra pode aparecer para quem olha. Cobrir a tela na troca e não guardar a palavra em nenhum lugar. |
| 7.3 | **Placar acumulado da noite por pessoa** | Soma os pontos de cada pessoa do grupo entre Impostor, Bandeiras e Forca no mesmo aparelho, com botão para zerar. O ranking atual é por jogo, e o Progresso é de quem usa o aparelho, não de cada pessoa da mesa. | M | 4 | Nomes ficam guardados no aparelho. Precisa de botão de zerar e de linha na política de privacidade. |
| 7.4 | **Qual bandeira? em times com troca de vez** | Dois times ou duplas se revezam: cada rodada é de uma pessoa, e o placar é por time. | M | 3 | A partida só grava ao fim das 10 rodadas (`FlagsGameView.nextRound`). Trocar de vez pede regra de placar e de quem desiste no meio. |
| 7.5 | **Sala de aula com equipes numeradas** | Professor usa Bandeiras ou Onde Estou? com "Equipe 1" a "Equipe 6", sem digitar nomes de alunos e sem guardar nada por equipe. | P | 3 | Uso com menores. Não guardar nomes, revisar o texto para escola e manter a política verdadeira. |
| 7.6 | **Tela externa só com a pista** | Com o aparelho em AirPlay ou ligado a uma TV, a tela de fora mostra só a pista, a pergunta ou a bandeira. Respostas e papéis ficam no celular de quem apresenta. | M | 3 | Espelhar a tela mostra tudo. Exige uma cena externa separada e teste com TV real. |
| 7.7 | **Pista lida em voz alta** | Botão que lê a pista ou a bandeira com a voz pt-BR do sistema (`AVSpeechSynthesizer`), para quem apresenta não precisar olhar a tela. Ajuda também quem tem baixa visão. | P | 3 | Volume na mesa. A voz muda de um aparelho para outro. Usar só a voz do sistema, sem rede, para manter o app offline. |
| 7.8 | **Cartão de resultado para o grupo** | Gera uma imagem com placar e rodada, sem palavra secreta, para enviar por Mensagens ou AirDrop. Hoje só o Quem Sou Eu compartilha resultado (`GameViews.swift`, perto da linha 950). | P | 4 | A imagem pode revelar a palavra ou o impostor. Renderizar só placar e os nomes que a pessoa escolheu. |
| 7.9 | **Código curto para repetir o mesmo sorteio** | Um aparelho mostra um código de 6 caracteres; outro digita e joga o mesmo sorteio de bandeiras. `FlagsEngine` já recebe um gerador de número injetado, então a semente é viável sem servidor. | M | 3 | Quem tem o código sabe as respostas. Só vale no modo treino, nunca para pontuação ou Desafio do dia. |
| 7.10 | **QR para trazer o placar de outro celular** | Um aparelho mostra um QR com o placar acumulado; outro lê com a câmera e importa, sem envio a nenhum servidor. | M | 2 | Pede permissão de câmera, o que contradiz "sem permissão de câmera" na política e na ficha. Mudar os dois juntos. |
| 7.11 | **Duelo de pistas com o mesmo personagem** | Quem pensa escolhe um personagem uma vez. Cada jogador tenta na sua vez, e vence quem chega com menos perguntas. | M | 3 | Se o app fizer perguntas diferentes a cada tentativa, a disputa não é justa. Usar a mesma sequência de perguntas nesse modo. |
| 7.12 | **Versão iPad para a mesa** | Layout de iPad com duas pessoas em lados opostos e textos que se leem de frente. Hoje o app é só iPhone (`TARGETED_DEVICE_FAMILY: "1"`). | G | 3 | Mais telas para testar, prints de iPad na ficha e revisão possivelmente mais longa. |
| 7.13 | **Desafio-surpresa antes da discussão** | No Impostor, uma carta sorteada antes da discussão pede algo leve, como "fale 10 segundos sem usar a letra A". Nada físico. | P | 3 | Desafio pode constranger. Lista curta e neutra, com opção de pular e de desligar. |
| 7.14 | **Títulos de humor da sessão** | No fim da noite, o app dá títulos como "Mais desconfiado" ou "Melhor blefe", calculados com os eventos do aparelho. Ficam só nesta sessão, fora das Conquistas. | P | 3 | Título pode ofender. Tom neutro, sem nome real de fora, e opção de desligar. |
| 7.15 | **Elenco salvo da mesa, só no aparelho** | Guarda os nomes do último grupo do Impostor para a próxima noite, com botão de apagar. Hoje os nomes não são guardados. | P | 3 | Nomes de pessoas no aparelho. A política (`PRIVACIDADE.md`, seção 2) precisa citar isso antes de publicar. |
| 7.16 | **Tela acesa durante a partida** | Mantém a tela ligada enquanto a partida roda (`isIdleTimerDisabled`), para o celular não apagar no meio da discussão. Não existe no código hoje. | P | 2 | Gasta bateria. Liberar a tela ao sair da partida e ao ir para segundo plano. |
| 7.17 | **Cartas impressas do Impostor em PDF local** | Gera no aparelho um PDF com uma carta por jogador (lugar ou "impostor"), para dobrar e distribuir sem tela. | M | 2 | Papel com o lugar fica à vista. O PDF só é salvo no aparelho, nunca enviado. |
| 7.18 | **Discussão de 60 segundos para rodada rápida** | A discussão do Impostor tem tempo fixo de 300 s (`discussionSeconds`). Permitir escolher 60, 120 ou 300 s no lobby. | P | 3 | Rodada curta pode ficar sem graça para quem gosta de conversar. Manter 300 s como padrão. |
| 7.19 | **Interruptor de modo família** | Um botão nos Ajustes limita Forca e Bandeiras ao nível 1 e esconde o Impostor. Os níveis já existem em cada jogo; falta um controle único. | P | 3 | Não basta para entrar na categoria Crianças. Ver 8.11 antes de qualquer mudança de categoria. |
| 7.20 | **Resumo de regras no passa o celular** | A tela de passar o celular ganha três linhas de regra para quem entra tarde na mesa. | P | 2 | Texto a mais atrapalha em rodada rápida. Mostrar só na primeira rodada ou para quem entra depois do início. |

## Frente 8: loja, ASO e crescimento orgânico

| # | Ideia | Descrição | Esforço | Impacto | Risco |
|---|---|---|---|---|---|
| 8.1 | **Páginas da loja por público** | Até 35 páginas personalizadas no App Store Connect, cada uma com prints e primeira linha próprios: família, escola, Forca e Onde Estou?. Cada link leva à página certa. | M | 4 | Cada página precisa de prints do build final. Começar com 3 ou 4, não com 35. |
| 8.2 | **Teste de ícone e prints na loja** | Product Page Optimization compara até três variações de ícone e de prints, sem novo build. | P | 3 | Sem tráfego suficiente o teste não decide nada. Não cobre título nem descrição. |
| 8.3 | **Eventos no App Store para as datas do ano** | Eventos gratuitos para Carnaval 2027, Festa Junina e Dia dos Pais, com arte e datas no App Store Connect. | P | 3 | Arte fora do tamanho exigido ou prazo de aprovação perdido. O texto do evento não pode prometer o que o app não tem. |
| 8.4 | **Links de campanha em cartazes e QR** | Links da App Store com parâmetro de campanha mostram a origem no App Store Connect, sem SDK nem código no app. | P | 3 | Não mede nada dentro do app. Se usar, a política deve dizer que a medição é só da Apple. |
| 8.5 | **Respostas padrão às avaliações** | Modelos em pt-BR para agradecer e orientar quem reclama, com o caminho do relato (botão no jogo e exportação em Ajustes). | P | 3 | Não pedir avaliação positiva nem oferecer nada em troca. Não prometer função que não existe, como a Forca em grupo. |
| 8.6 | **Kit de imprensa para criadores** | Uma folha em PDF com ícone, 6 prints, descrição de 3 linhas e contato genérico. Sem logo de terceiros. | P | 2 | Contato pessoal exposto. Usar endereço genérico, como a política exige. |
| 8.7 | **Landing page estática em site/** | Uma página com FAQ, prints e botão da App Store, com dados estruturados do app (SoftwareApplication). | M | 3 | Sem scripts de medição, para a página de privacidade continuar verdadeira. Não copiar a ficha palavra por palavra. |
| 8.8 | **Páginas por tema de busca** | Uma página para cada termo de busca, como "quiz de bandeiras", "forca em português" ou "jogo de adivinhar personagem", cada uma com texto próprio. | M | 3 | Texto fraco ou repetido não ranqueia. O texto precisa ser original, como a ficha exige. |
| 8.9 | **Ícone alternativo de época** | Ícone de festa ou de Natal escolhido nos Ajustes, via `CFBundleAlternateIcons`. | M | 2 | A revisão olha o ícone alternativo. Não muda a ficha da loja e pode confundir quem baixou o oficial. |
| 8.10 | **Apple Search Ads com teto mensal** | Campanha pequena nas palavras da ficha, com orçamento máximo por mês e revisão semanal dos termos de busca. | M | 3 | Gasto sem teto. Marcas de terceiros ficam de fora, como já está na ficha. |
| 8.11 | **Testar categoria secundária** | Acrescentar Família ou Educação como categoria secundária, se o conteúdo couber nas regras. Conferir a lista de categorias no App Store Connect. | P | 3 | Essas categorias têm exigências extras, e a Crianças tem regras próprias. Pode atrasar a versão. |
| 8.12 | **Classificação etária refeita** | Responder de novo o questionário de classificação antes da 2.5.0. Usar "Para toda a família" só se a resposta levar a essa faixa. | P | 2 | O questionário pode subir a faixa. Guardar a resposta usada. |
| 8.13 | **Cartão de curiosidade para redes** | Gera uma imagem com a curiosidade do personagem, a mesma que aparece na tela, para compartilhar. | M | 3 | A curiosidade pode vir da IA no aparelho e estar errada. Auditar antes de liberar o botão. |
| 8.14 | **Página de transparência do conteúdo** | Explica como as respostas e curiosidades são revisadas e como relatar um erro. Não promete revisão que não foi feita. | P | 3 | Pelo plano 2.3.0, a revisão humana ainda estava aberta (`docs/roadmap-2.3.0/revisao-humana/`). Escrever só o que está feito. |
| 8.15 | **Ficha em inglês só para a loja** | Texto de loja em inglês, dizendo que o jogo é em português. O jogo continua em pt-BR. Diferente do item 92 do plano 2.3.0, que é tradução do jogo. | P | 2 | A Apple pode exigir que os metadados batam com o idioma do app. Confirmar antes de criar a localização. |
| 8.16 | **Página de novidades gerada pela nota** | O site publica o "O que há de novo" a partir de `scripts/release_notes.py`, sem RSS e sem e-mail. | P | 2 | Texto duplicado com a ficha. Conferir datas e versões a cada publicação. |
| 8.17 | **Folha para escolas e bibliotecas** | Uma página com como usar o jogo em sala e na biblioteca (sem nomes, por equipes), com link para a ficha. | P | 2 | Uso com menores. Não citar ganho pedagógico sem estudo. |
| 8.18 | **Clipe de 6 segundos em loop** | Corte de 6 s em loop, sem narração e com legenda, tirado do vídeo de CI (`ios-screenshots.yml`), para site e redes. | P | 3 | Depende do CI, que pode estar parado por cobrança do GitHub. Se estiver, gravar no Simulator com o build final. |
| 8.19 | **Convite pronto para o Desafio do dia** | Texto curto para mandar no grupo, sem revelar a palavra: "Desafio do dia: 6 letras, quem acerta primeiro?". | P | 2 | Pode virar spam. Sem link com rastreio. |
| 8.20 | **Ficha em português de Portugal** | Texto de loja em pt-PT para a loja portuguesa, sem mudar o jogo. | P | 2 | O jogo usa vocabulário, pessoas e lugares do Brasil. A ficha pt-PT não pode prometer o que não existe. |
