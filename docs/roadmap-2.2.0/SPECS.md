# Roadmap 2.2.0 — Especificação dos 4 sub-jogos offline

Status: rascunho para revisão. Base: `docs/DESIGN_2.0.md` e `iosApp/Sources/Geo/GeoGameView.swift`. Nada aqui altera código em `iosApp/Sources`.
Entregas: 2.2.0 = Bandeiras e Forca; 2.3.0 = Filme e Logo (só texto). Dados e esquema: `ESQUEMA_UNICO.md`.
Idioma: PT-BR. Tudo offline: sem conta, sem rede, nada sai do aparelho.

Jogos: **Qual bandeira?**, **Qual o filme?**, **Qual é a marca?** (2.3.0, só texto; "Qual a logo?" fica para a versão com imagem, 2.4.0) e **Forca Brasileira**.

---

## 0. Padrões comuns (valem para os 4)

### Visual
- Fundo `DS.Color.bgImmersive`. Cartões `.dsCard(dark: true)` em `DS.Color.surfaceDark`. Texto `textPrimaryDark`; microcopy `textSecondaryDark`.
- Cabeçalho fixo na partida com `DSMicroLabel`: "RODADA 3 DE 10 · 240 PTS", com `.monospacedDigit()`.
- Barra inferior fixa translúcida (`.ultraThinMaterial`, filete de 0,5 pt), no padrão de `GeoBottomBar`. Um único CTA lime (`DSPrimaryButtonStyle`, texto `textOnLime`). Ações secundárias com `DSGhostButtonStyle`. Coral só para erro e para "Sair da partida".
- Acerto e erro sempre com ícone e texto (`checkmark` ou `xmark`), nunca só com cor.
- Emoji aparecem só como conteúdo da pista do Qual o filme. Em todo o resto, SF Symbols.
- `PrivacyShield` em toda tela de partida.

### Motor e IA
- O motor (Swift, determinístico) decide opções, pistas, normalização de respostas, pontuação e sorteio. A IA nunca escolhe a resposta nem julga acerto.
- IA on-device (`GameAI`, iOS 26+ com Apple Intelligence) só reescreve dica e escreve reação curta do narrador.
- O texto canônico do catálogo aparece na hora. A versão da IA só substitui se chegar em até 4 s (`GameAIEngine.timeout`), passar na checagem de termos proibidos e o token da rodada ainda for o atual. É o mesmo padrão de `GeoGameView.rephraseClue`.
- Sem IA: o jogo é idêntico e não mostra aviso.

### Pontuação comum
- Rodada vale até 100. Acerto nunca fica abaixo de 10 (piso). Erro e dica têm custo fixo. Rodada perdida ou pulada vale 0.
- Solo, estrelas: 80% ou mais do máximo = 3; 50% ou mais = 2; abaixo = 1.
- Recorde local por jogo e modo (`quiz.<jogo>.<modo>`, AppStorage em JSON, como `CaseProgressStore`).

### Opções (regra única)
- Bandeiras e Logos: sempre **4 opções** (1 certa e 3 distratores). O conversor exige ao menos 4 itens por nível (bandeiras) e por categoria (logos), então não existe rodada com 3 opções.
- Distratores do mesmo nível de dificuldade. Bandeiras: primeiro os `alternativas` (países de aparência parecida) do mesmo nível; depois países do mesmo continente e nível; por último, qualquer país do mesmo nível. Logos: marcas da mesma categoria (setor).
- Filme e Forca não têm múltipla escolha: o Filme pede digitação com sugestões, a Forca é letra a letra.

### Modos
- **Solo:** 1 jogador contra o aparelho. Sem cronômetro.
- **Passa o celular:** 2 a 6 jogadores, nomes de 1 a 12 caracteres. A vez gira a cada rodada. Handoff "Vez de {nome}" com "Estou pronto", no padrão do Impostor. Placar individual. Empate no topo: uma rodada extra.
- Sorteio sem repetição dentro da sessão. Se o banco acabar, reinicia em silêncio.

### Entrada e estados globais
- Seção "Jogos rápidos" na tela inicial, com 4 cartões. Não entram como 4 itens na lista de modos. Decisão em aberto.
- Ao ir para segundo plano, a partida é pausada e retomada com "Continuar partida". Em Forca, a palavra secreta é apagada.
- Falha ao gravar recorde: a partida segue sem recorde e sem alerta técnico.

### Métricas: nota
O app não rastreia nada. Métricas por jogo exigem uma escolha: (a) só App Store Connect, TestFlight e feedback; ou (b) contadores locais agregados, que mudam o rótulo de privacidade. Decisão em aberto. As metas de cada jogo são metas de design.

---

## 1. Qual bandeira?

**Objetivo.** Reconhecer o país pela bandeira, entre quatro opções.

**Telas**
1. Menu: seletor Solo / Passa o celular, recorde e CTA "Começar partida".
2. Jogadores (só passa o celular): de 2 a 6 campos de nome, CTA "Começar".
3. Handoff (só passa o celular): "Vez de {nome}", CTA "Estou pronto".
4. Rodada: bandeira (até 240 pt de largura), 4 opções, pistas e "Não sei". Sem CTA: tocar numa opção responde.
5. Resposta: a correta fica em lime; a errada, em coral com ícone `xmark`. Frase do narrador. CTA "Próxima rodada" (na última, "Ver resultado").
6. Resultado: pontos, estrelas, placar por jogador (passa o celular). CTA "Jogar de novo"; ghost "Voltar ao menu".

**Regras**
- Partida de 10 rodadas, em solo e em passa o celular. Máximo 1.000 pontos.
- Opções: 4, como na seção 0. Os distratores vêm de `alternativas` e completam pelas regras da seção 0.
- Erro: −25 e a opção some. No 3º erro, a rodada termina com 0 e mostra a resposta.
- "Não sei": 0 pontos e mostra a resposta.

**Pistas.** As 3 dicas do catálogo (`pistas`, nesta ordem) e a primeira letra. Dica 1 é grátis. "Dica 2 · −15" e "Dica 3 · −15" revelam as dicas seguintes, cada uma uma vez por rodada. "Primeira letra · −20" pode ser pedida a qualquer momento, uma vez por rodada. Os textos das dicas não citam o nome do país (validado pelo conversor).

**Pontuação**
- Acerto = 100 − 25 × erros − 15 (dica 2, se usada) − 15 (dica 3, se usada) − 20 (letra, se usada), com piso 10.
- Exemplos: sem ajuda = 100. Um erro = 75. Dica 2 e um erro = 60. Dica 2, dica 3, letra e dois erros = 10 (piso).
- Máximo da partida: 1.000.

**Progressão**
- Rodadas 1 a 3, fácil: nível 1 (40 países, os mais conhecidos).
- Rodadas 4 a 7, médio: nível 2 (50 países).
- Rodadas 8 a 10, difícil: nível 3 (30 países).
- Banco atual: 120 países. A meta de 193 (ONU) ou 195 não foi atingida; ver ROADMAP.md, riscos.

**Modos.** Solo e passa o celular seguem as mesmas regras. No passa o celular, só quem tem a vez responde e o app aceita uma resposta por rodada. Com 3 jogadores, as 10 rodadas se dividem em 4, 3 e 3.

**Dados (esquema único).** Capital em `extras.capital`; cores em `extras.coresDaBandeira`. Em cinco países com capital disputada, o campo traz a capital mais reconhecida e `extras.dica` cita a outra: Bolívia (La Paz; Sucre é a constitucional), África do Sul (Pretória; Cidade do Cabo e Bloemfontein), Países Baixos (Amsterdã; a sede do governo fica em Haia), Israel (Jerusalém; Tel Aviv sedia a maioria das embaixadas) e Costa do Marfim (Yamoussoukro; Abidjan é a maior cidade). A `dica` não entra nas pistas.

**IA.** Só a frase do narrador após a resposta: até 12 palavras, pt-BR, usando apenas a ficha do catálogo (capital, continente, cores). Resposta que cite outro país é descartada. Texto canônico: "Bandeira da {país}. Capital: {capital}."

**Vazio e erro**
- Uma bandeira não carrega: a rodada é trocada e não conta.
- Catálogo não carrega: "Não foi possível carregar as bandeiras.", com "Tentar de novo" e ghost "Voltar ao menu".
- Nível com menos de 4 países: não deve ocorrer, porque o conversor bloqueia a geração.

**Acessibilidade**
- A bandeira tem descrição neutra montada de `extras.coresDaBandeira`, sem o nome do país. Exemplo: "Cores: verde, amarelo, azul e branco." A descrição de forma ("três faixas horizontais") não está no catálogo; se for desejada, entra como campo novo.
- Opções são botões ("Opção: Peru"). Opção eliminada fica desabilitada e é lida como "Opção eliminada".
- Anúncio com `UIAccessibility.post(.announcement)`: "Errado. Restam 3 opções. −25 pontos."
- Alvos de 44 pt. Em 360 pt, as opções empilham. Funciona em Dynamic Type de acessibilidade.
- Reduzir movimento: sem flip; só fade de 150 ms.

**Copy das 3 telas principais**
- *Menu:* micro-label "JOGO RÁPIDO · SOLO OU EM GRUPO". Título "Qual bandeira?". Corpo "Reconheça o país pela bandeira. Cada dica custa pontos, e cada erro também." Recorde "Melhor partida: 720 de 1.000 pts". CTA "Começar partida".
- *Rodada:* micro-label "RODADA 3 DE 10 · 240 PTS". Título "De qual país é esta bandeira?". Pistas "Dica 2 · −15 pts", "Dica 3 · −15 pts" e "Primeira letra · −20 pts". Ghost "Não sei: pular com 0 pontos".
- *Resultado:* "PARTIDA ENCERRADA". Título "Você acertou 7 de 10". Corpo "720 de 1.000 pontos. ★★ Bom faro para bandeiras." CTA "Jogar de novo"; ghost "Voltar ao menu". O feedback de erro diz: "Não era Peru. Era Bolívia. Você perdeu 25 pontos."

**Polimento**
1. **Toque com resposta.** A opção tocada encolhe para 97% em 80 ms e volta com mola curta. A correta sobe em até 280 ms. Com Reduzir movimento, só o fade de 150 ms.
2. **Háptico por evento.** `.success` no acerto, `.error` no erro e `.light` quando uma pista elimina opções. "Não sei" não vibra. O iOS já silencia o háptico com a vibração do sistema desligada; o app não cria botão próprio.
3. **Sequência sem pontos extras.** Selo "3 seguidas" no cabeçalho a partir de 3 acertos seguidos. Zera com erro ou pista. Não muda a pontuação: aparece só no selo, no resultado e na frase do narrador.
4. **Bandeira que se revela.** Ao fim da rodada, a bandeira entra por uma máscara de cima para baixo em 150 ms, e o nome aparece em fade logo depois. No erro, a opção errada apaga antes de a correta acender.
5. **Celebração contida.** No fim da partida, as estrelas preenchem uma a uma, 120 ms cada, com `.success` duplo. Sem confete em tela cheia. Partida de 1.000 pontos ganha uma linha no resultado, não uma animação extra.
6. **Modo baixa visão.** Chave no menu: bandeira até 320 pt (exceção ao limite de 240 pt), opções em uma coluna com texto no tamanho do Dynamic Type e borda de 2 pt, para o contraste não depender só de cor. A descrição neutra continua no VoiceOver.

**Metas de design**
- Acerto por nível: fácil 75% ou mais; médio de 50% a 70%; difícil de 30% a 50%. Fora disso, recalibrar o nível.
- Rodadas com pista: 40% ou menos.
- Partidas concluídas: 85% ou mais das iniciadas (exige telemetria).
- Falhas de imagem no TestFlight: zero.

**Riscos**
- Nome, capital, continente, dicas e nível de cada país precisam de auditoria humana antes de publicar (AUDITORIA_BANDEIRAS.md, seção 3.6). O simulador não mostra respostas erradas.
- Bandeiras quase iguais: Indonésia e Mônaco (vermelha sobre branca) e Romênia e Chade (azul, amarela e vermelha na vertical). Os distratores precisam separar esses pares; o catálogo os marca em `alternativas`.
- Lista de países: Palestina, Kosovo e Vaticano ficam fora; Taiwan entra (decisão da auditoria, a confirmar). Kosovo (XK) já é bloqueado pelo validador de ISO.
- Peso dos assets: 120 SVG hoje, até 3 MB; se a lista chegar a 193 ou 195, o teto sobe junto.

---

## 2. Qual é a marca? (Qual a logo?, na 2.4.0)

**Versões.** 2.3.0: só texto, sem imagem nem recorte (decisão fechada). Título na 2.3.0: "Qual é a marca?", como no PLANO. 2.4.0 (condicional): com imagem, conforme as regras abaixo, só com licença por marca.

**Objetivo.** Reconhecer a marca pelas pistas (texto na 2.3.0; recorte na 2.4.0).

**Telas.** As mesmas de Qual bandeira? (Menu, Jogadores, Handoff, Rodada, Resposta, Resultado), com os mesmos componentes. Na rodada, aparecem as pistas de texto (2.3.0) ou a logo (2.4.0).

**Regras**
- 10 rodadas, em solo e em passa o celular. Máximo 1.000 pontos.
- Na 2.3.0, a rodada começa com a pista 1 de texto (grátis). Na 2.4.0, começa com um recorte central de 25% da logo, em tons de cinza.
- Opções: 4, como na seção 0: a marca certa e 3 do mesmo setor.
- Erro: −25. No 3º erro, a rodada termina com 0 e mostra a resposta.

**Pistas (progressão).** Cada marca tem 4 pistas de texto (`pistas`, nesta ordem).
- Pista 1 (setor, texto neutro, por exemplo "Setor: alimentos"): grátis, na abertura da rodada.
- "Próxima pista · −15" (2.3.0): revela a pista 2, depois a 3 e a 4. Até três vezes por rodada. Na 2.4.0, esta posição é "Mais da logo · −15": o recorte sobe para 60% e a logo volta a ter cor.
- "Ver primeira letra · −20": uma vez por rodada.
- Nenhuma pista é obrigatória.

**Pontuação**
- Acerto = 100 − 25 × erros − 15 por pista paga usada (pistas 2 a 4, até 3) − 20 (letra), com piso 10.
- Exemplos: sem ajuda = 100. Um erro = 75. Pistas 2 e 3 e um erro = 45. Pistas 2 a 4, letra e dois erros = 10 (piso).
- Máximo da partida: 1.000.

**Progressão de dificuldade**
- Rodadas 1 a 3: nível 1, marcas muito conhecidas (42 marcas).
- Rodadas 4 a 7: nível 2 (47 marcas). Rodadas 8 a 10: nível 3, com marcas brasileiras e de nicho (11 marcas; ver ROADMAP.md, risco de repetição).
- Banco: 100 marcas, 4 pistas cada.

**Modos.** Iguais aos de Qual bandeira?. Não há informação oculta na tela, então o handoff só troca a vez.

**IA.** Reescreve a pista 1 (setor) como frase de narrador de até 10 palavras, sem citar a marca nem termos da ficha proibidos. Escreve também uma frase de reação após a resposta. Texto canônico: o do catálogo.

**Vazio e erro**
- Marca sem as 4 pistas de texto: o conversor bloqueia a geração. No app, a rodada sai do banco e não conta. Na 2.4.0, também logo sem arquivo ou com licença removida.
- Nível esgotado: usa o banco geral.
- Catálogo não carrega: igual a Qual bandeira?.

**Acessibilidade**
- Pistas lidas como texto. O nome da marca nunca aparece antes da revelação.
- Ao revelar uma pista paga, anúncio: "Pista 2 de 3. −15 pontos."
- Na 2.4.0: descrição neutra da logo em tons de cinza, sem nome da marca, e anúncio "Logo revelada em 60% e em cor.", ao mudar o recorte.
- Mesma base: botões de 44 pt, reduzir movimento, ícone com texto em acerto e erro.

**Copy das 3 telas principais**
- *Menu:* título "Qual é a marca?" (2.3.0). Corpo "Descubra a marca pelas pistas. Cada pista extra custa pontos." CTA "Começar partida".
- *Rodada:* micro-label "RODADA 4 DE 10 · 310 PTS". Título "Qual marca é esta?". Pistas "Próxima pista · −15 pts" e "Ver primeira letra · −20 pts" (2.3.0). Na 2.4.0, "Mais da logo · −15 pts".
- *Resultado:* "Você reconheceu 6 de 10 marcas." Corpo "720 pts. ★★ Bom olho para logos." CTA "Jogar de novo".

**Polimento**
1. **Pistas que empilham.** Cada pista revelada entra como cartão que se acomoda sob a anterior, com mola de 220 ms. A pista paga leva o custo no rótulo. Com Reduzir movimento, sem mola.
2. **Háptico de pista.** `.light` ao revelar pista paga, `.success` no acerto e `.error` no erro.
3. **Nome que se escreve.** Na revelação, o nome aparece letra a letra, 20 ms cada, no máximo 280 ms. Se errou, o nome aparece de uma vez. Com Reduzir movimento, de uma vez.
4. **Conquistas de marca.** Duas conquistas locais: "Cinco setores" (acertar marcas de cinco setores diferentes numa partida) e "Sem pista paga" (acertar três seguidas sem pista extra). Gravadas em `quiz.logos.conquistas`.
5. **Voz do narrador: IA com fallback.** Após a resposta, a IA on-device escreve uma frase de até 10 palavras, em tom sóbrio ou leve, sem citar a marca. Se a IA não estiver disponível, passar de 4 s ou falhar na checagem, vale o texto canônico: "Era {marca}, do setor de {setor}."
6. **Modo leitura em voz alta.** Chave no menu: ao revelar cada pista, o sintetizador do iOS a lê (pt-BR, offline). Desligado por padrão. Com VoiceOver ligado, não lê duas vezes.

**Metas de design**
- Acerto de 45% a 65%.
- Pistas pagas em média de 1,5 ou menos por rodada.
- Zero pedidos de remoção de marca.

**Riscos**
- Marcas registradas. Usar logo de terceiros exige licença ou direito de uso. A revisão da App Store (diretriz 5.2.1, propriedade intelectual) pode rejeitar o app, e os titulares podem pedir remoção.
- **Decisão fechada:** a 2.3.0 sai só com texto, sem nenhuma imagem de marca. Imagem fica para a 2.4.0, e só com licença assinada por marca.
- Sem imagem, o jogo perde apelo visual. A meta de acerto precisa de recalibração com a auditoria de marcas (PLANO, seção 11).
- Alternativa com logos autorais de categoria, sem marca real: perde o apelo do jogo.
- Curadoria: 100 marcas, 4 pistas cada (dados atuais). Fatos e descrições de logotipo ainda sem auditoria humana (AUDITORIA_LOGOS.md, seção 5). Na 2.3.0 basta o texto das pistas; versões coloridas e recorte só na 2.4.0.

---

## 3. Qual o filme?

**Objetivo.** Adivinhar o título pelas pistas em emoji, digitando ou escolhendo uma sugestão.

**Telas.** Menu, Jogadores (passa o celular), Handoff (passa o celular), Rodada, Resposta, Resultado.

**Regras**
- 8 rodadas, em solo e em passa o celular. Máximo 800 pontos.
- Cada filme tem 3 linhas de emoji, em três níveis de tamanho: linha 1 com 3 ou 4 emojis; linha 2, com 4 ou 5; linha 3, com 5 ou 6. Mais 2 pistas em texto, gênero e década, calculadas de `categoria` e `extras.ano`.
- Curadoria: 2 revisores. Cada linha de emoji precisa ser inequívoca.
- Resposta digitada, com sugestões a partir de 2 letras (até 5, do banco). Teclado com autocorreção desligada.
- Normalização: sem diferença de caixa ou acento, espaços duplos ignorados, artigos iniciais opcionais (o, a, os, as, um, uma). Aceita aliases: título original e título em PT-BR.
- Erro: −20. No 3º erro, a rodada termina com 0 e mostra o título.

**Pistas (progressão)**
- Linha 1 de emoji: grátis.
- "Próxima linha de emoji · −10" revela a linha 2; pedida de novo, revela a linha 3 (outros −10).
- "Gênero · −15" e "Década · −15". Cada uma uma vez.

**Pontuação**
- Acerto = 100 − 20 × erros − 10 × linhas extras − 15 (gênero) − 15 (década), com piso 10.
- Exemplos: só a linha 1 e dois erros = 60. Linhas 2 e 3 mais gênero = 65. Linha 2, década e um erro = 55.
- Máximo da partida: 800.

**Progressão de dificuldade**
- Rodadas 1 a 3: nível 1, títulos muito conhecidos.
- Rodadas 4 a 6: nível 2. Rodadas 7 e 8: nível 3, com nacionais e clássicos.
- Banco: 150 títulos (60 de nível 1, 65 de nível 2 e 25 de nível 3).

**Modos.** Passa o celular: a vez gira. Só quem tem a vez digita; as sugestões ficam visíveis para o grupo, e o palpite em voz alta não conta.

**IA.** Reescreve a pista de gênero como dica de narrador (até 10 palavras), sem o título nem partes do título com mais de 3 letras. Reação curta após a resposta, usando a ficha (diretor, ano, gênero). A IA nunca gera emoji: as linhas são sempre do catálogo.

**Vazio e erro**
- Texto sem correspondência: "Esse título não está na lista. Escolha uma sugestão." Não é erro e não custa pontos.
- Linha de emoji sem dados: a rodada é trocada.
- Linha de emoji fora da faixa do seu nível (3-4, 4-5 ou 5-6): erro de dado, bloqueado pelo conversor.
- Banco esgotado: reinicia.

**Acessibilidade**
- As linhas de emoji são ocultas do VoiceOver. No lugar, lê-se o rótulo do catálogo: "Pista 1: tubarão, onda e barco".
- Campo com rótulo "Título do filme". Cada sugestão é um botão.
- Custo lido em cada pista: "Gênero, custa 15 pontos".
- Dynamic Type: as linhas quebram em duas, e os emoji acompanham o tamanho do texto.
- Reduzir movimento: as linhas aparecem sem escalonamento.

**Copy das 3 telas principais**
- *Menu:* título "Qual o filme?". Corpo "Adivinhe o título pelos emojis. Digite ou escolha uma sugestão." CTA "Começar partida".
- *Rodada:* micro-label "RODADA 2 DE 8 · 180 PTS". Título "Que filme é esse?". Campo "Digite o título". Pistas "Próxima linha · −10 pts", "Gênero · −15 pts", "Década · −15 pts". Erro: "Não é esse. −20 pontos. Restam 2 tentativas."
- *Resultado:* "Você acertou 5 de 8." Corpo "Tubarão (1975). Você usou 2 pistas." CTA "Jogar de novo".

**Polimento**
1. **Sugestões que entram.** As sugestões surgem sob o campo em 120 ms, e a tocada ganha destaque de 1 pt com `.selection`. Com Reduzir movimento, sem deslize.
2. **Háptico por linha.** `.light` ao revelar linha paga, `.success` no acerto e `.error` no erro. Tocar uma sugestão usa só `.selection`.
3. **Linha de emoji que aparece.** Cada emoji da linha nova entra com atraso de 40 ms, no máximo 240 ms no total. Com Reduzir movimento, a linha inteira aparece de uma vez, como já definido.
4. **Sequência com pouca ajuda.** Selo "3 seguidas sem pista paga" no cabeçalho. Só cosmético: não altera a pontuação, e zera com linha paga ou erro.
5. **Conquistas de cinéfilo.** Três conquistas locais: "Década certa" (acertar sem pedir a pista de década), "Sem gênero" (acertar sem pedir a pista de gênero) e "Cinema de bolso" (somar 10 acertos entre partidas). Cada uma vira uma linha no resultado. Gravadas em `quiz.filme.conquistas`.
6. **Cartão de revelação.** Ao acertar, o título, o ano e o gênero entram num cartão que assenta com mola de 200 ms. A frase do narrador (IA ou texto canônico) entra abaixo. Sem confete.

**Metas de design**
- Acerto de 40% a 60%.
- Pelo menos 70% das respostas vêm de sugestão, não de digitação livre.
- "Título não encontrado" em 15% ou menos das tentativas. Acima disso, faltam aliases.
- Linhas de emoji em média de 2 ou menos por rodada.

**Riscos**
- Emoji ambíguos: um tubarão pode lembrar outro filme. A revisão cruzada precisa ser feita antes de publicar.
- A renderização de emoji muda entre versões do iOS. Testar em todas as versões suportadas pelo app.
- Títulos são nomes de obras e podem ser usados. Não usar pôsteres nem copiar sinopses.
- Exceção à regra "sem emoji na UI": aprovada aqui só como conteúdo da pista.

---

## 4. Forca Brasileira

**Objetivo.** Adivinhar palavra ou frase em português, letra por letra, antes que a forca fique completa.

**Telas: solo**
Menu (Solo ou Passa o celular), Rodada, Resultado da palavra (repete 5 vezes) e Resultado final.

**Telas: passa o celular**
Menu, Jogadores, Handoff "Quem escolhe", Escolha da palavra (tela protegida), Handoff "Entregue o celular ao grupo", Rodada, Resultado da palavra e Resultado final. A cada palavra, o escolhedor gira.

**Regras**
- Solo: 5 palavras, em 5 categorias diferentes, sorteadas entre as 10 do banco. Níveis por rodada: 1, 1, 2, 2 e 3. Máximo 500 pontos.
- Banco de 650 palavras em 10 categorias (65 em cada): 195 de nível 1, 295 de nível 2 e 160 de nível 3. Palavras de 4 a 12 letras, sem espaço nem hífen. Não há frases.
- 6 erros e a palavra é perdida. A forca tem cabeça, tronco, dois braços e duas pernas.
- Teclado de 26 letras. A variante acentuada conta como a letra base: A, Á, Â, Ã e À contam como A; Ç conta como C. Letra já usada fica desabilitada e não gasta vida.

**Pistas (progressão)**
- Categoria: sempre visível, grátis.
- "Dica escrita · −20": frase de uma linha do banco.
- "Revelar uma letra · −15": mostra uma consoante correta sorteada. Uma vez por palavra.
- Nível por rodada (o tamanho não define mais o nível): rodadas 1 e 2 de nível 1; 3 e 4 de nível 2; 5 de nível 3.

**Pontuação**
- Acerto = 100 − 12 × erros − 20 (dica) − 15 (letra revelada), com piso 10. Palavra perdida vale 0.
- Exemplos: sem erro e sem pista = 100. Dois erros e dica = 56. Seis erros = 0.
- Dica grátis ou paga: ver decisões em aberto. Este documento segue o custo de −20.
- Estrelas solo: 80% ou mais de 500 = 3; 50% ou mais = 2; abaixo = 1.

**Palavra do dia (solo).** Uma palavra por dia, igual para todos os aparelhos com o mesmo banco. A data é a de Brasília (fuso `America/Sao_Paulo`, UTC−3), não a do aparelho. Fórmula: k = dias desde 2026-01-01 na data de Brasília; i = (k × 311) mod N, com N = 650; a palavra é o item de índice i (base 0) de `build/forca.json`, na ordem por `id`. Como 311 é primo e não divide 650, o ciclo tem 650 dias. Sem rede, sem conta. Mesmas pistas e pontuação do solo; uma partida por dia por aparelho; recorde próprio (`quiz.forca.dia`). Não entra no sorteio da sessão. No menu solo, botão secundário (ghost) "Palavra do dia" ao lado do CTA. Trocar o banco ou a ordem muda a palavra dos dias seguintes, por isso o banco fica congelado antes do lançamento da 2.2.0. A fórmula SHA-256 foi removida.

**Passa o celular (regras próprias)**
- Escolhedor: gira a cada palavra, na ordem dos jogadores. Com 2 jogadores, eles se alternam.
- Escolha: palavra de 4 a 12 letras (só letras, sem espaço), com o mesmo limite do banco, e dica obrigatória de até 60 caracteres. O campo começa oculto e tem o botão "Mostrar palavra".
- Grupo: adivinha junto, no mesmo teclado.
- Placar de equipe: 100 − 12 × erros − pistas (piso 10), quando o grupo acerta.
- Escolhedor: 50 quando o grupo perde a palavra; 0 quando acerta.
- **Decisão em aberto:** ranking. Proposta: sem vencedor único; equipe e escolhedores aparecem em placares separados.

**IA.** Reescreve a dica escrita em uma linha de até 12 palavras, em pt-BR. Proibido: a palavra, a palavra sem acento e qualquer termo de mais de 3 letras dela. Palavras personalizadas do passa o celular nunca passam pela IA. Sem reação de narrador: na forca, a IA só mexe na dica.

**Vazio e erro**
- Palavra personalizada inválida (vazia, com menos de 4 letras, com número, espaço ou símbolo, ou com mais de 12 letras): "Use só letras, de 4 a 12." CTA desabilitado, com o motivo embaixo.
- Dica vazia: "Escreva uma dica para o grupo." CTA desabilitado.
- Banco não carrega: "Não foi possível carregar as palavras.", com "Tentar de novo".
- Banco esgotado na sessão: reinicia sem aviso.
- App sai do primeiro plano durante a escolha: palavra apagada, e volta-se ao handoff "Quem escolhe".

**Acessibilidade**
- Palavra lida como "Palavra: C, A, V, A, L, O. Seis letras. Categoria: bichos."
- Letras do teclado: "Letra A, ainda não usada"; "Letra B, usada, não existe"; "Letra C, usada, existe".
- O desenho da forca fica oculto do VoiceOver. No lugar, lê-se "4 erros de 6".
- Teclado com botões de 44 pt em grade de 7 colunas, que cabe em 360 pt.
- Campo de palavra secreta com rótulo "Palavra secreta, oculta". O botão "Mostrar palavra" informa o estado.
- Reduzir movimento: o boneco aparece sem animação.

**Copy das 3 telas principais**
- *Menu:* título "Forca Brasileira". Corpo "Adivinhe a palavra letra por letra. Seis erros e a forca cai." CTA "Começar partida".
- *Rodada:* micro-label "PALAVRA 2 DE 5 · BICHOS · 3 ERROS DE 6". Palavra "C _ V _ L O". Pistas "Dica escrita · −20 pts" e "Revelar uma letra · −15 pts".
- *Resultado:* com acerto, "Palavra adivinhada! CAVALO. +56 pontos." Com perda, "A forca caiu. A palavra era CAVALO." CTA "Próxima palavra".
- *Escolha (passa o celular):* título "Escreva a palavra secreta". Corpo "Ninguém mais pode ver esta tela. Escreva também uma dica." CTA "Confirmar palavra".

**Polimento**
1. **Letra que cai.** A letra digitada desce 12 pt em 120 ms até o espaço da palavra. Acerto acende o espaço; erro risca a tecla no teclado. Com Reduzir movimento, sem queda.
2. **Háptico por resultado.** `.soft` em letra certa, `.rigid` em letra errada, `.success` ao completar a palavra e `.error` quando a forca cai. Revelar letra com pista paga usa `.light`.
3. **Forca que se desmonta.** Ao perder, as peças do boneco caem uma a uma, 80 ms cada, e a palavra aparece por último. Ao ganhar, a palavra se acende letra a letra, 20 ms cada, no máximo 280 ms. Com Reduzir movimento, tudo aparece de uma vez.
4. **Sequência da palavra do dia.** Selo "Dias seguidos: 4" ao concluir a palavra do dia. Falhar um dia zera. Só local, em `quiz.forca.dia.sequencia`. Sem pontos extras.
5. **Conquistas locais.** Três conquistas: "Sem erro" (palavra sem nenhum erro), "Sem ajuda" (sem dica nem letra revelada) e "Cinco de cinco" (acertar as 5 palavras do solo). Cada uma vira uma linha na tela final. Gravadas em `quiz.forca.conquistas`.
6. **Cortina no handoff.** No passa o celular, a tela "Entregue o celular ao grupo" fica com a palavra oculta. Ao tocar "Estou pronto", a rodada abre com uma cortina de 200 ms. Com Reduzir movimento, a cortina some.

**Metas de design**
- Palavras adivinhadas: 60% ou mais.
- Erros médios por palavra: 3 ou menos.
- Dica usada em 50% das palavras ou menos.
- Abandono na escolha: menos de 10%.
- Palavras personalizadas rejeitadas: menos de 20%.

**Riscos**
- Ortografia do banco (acentos e ç) e palavras ambíguas. Exemplo: "manga" pode ser fruta ou peça de roupa. Cada entrada precisa de um único sentido.
- Palavrões e termos tabu: lista de bloqueio aplicada também às palavras personalizadas.
- Escolha em grupo: quem escolhe pode ser visto pelos outros. Mitigação: `PrivacyShield`, campo oculto e handoff.
- Ranking do passa o celular ainda não decidido.
- Risco de a IA vazar a palavra. A checagem reduz o risco, mas não o zera. Se a checagem falhar, o texto canônico é o que aparece.

---

## Decisões fechadas
1. Logo: 2.3.0 só com texto, sem imagem de marca. Imagem só na 2.4.0, com licença por marca. Título na 2.3.0: "Qual é a marca?". Quatro pistas de texto por marca.
2. Palavra do dia: igual para todos com o mesmo banco (data de Brasília), por (k × 311) mod N sobre o banco ordenado por `id`. Só no solo da Forca. Sem SHA-256.
3. Forca: palavras de 4 a 12 letras; 5 palavras por partida, com níveis 1, 1, 2, 2 e 3.
4. Filme: 3 níveis de emoji, com 3-4, 4-5 e 5-6 emojis por linha.
5. Bandeiras: capital e cores em `extras` (esquema único); 4 opções por rodada; capital com ressalva em `extras.dica`.
6. Pontuação e opções: a seção 0 e as seções 1 a 4 valem igual para o PLANO_TECNICO.md.

## Decisões em aberto
1. Métricas: só App Store Connect e TestFlight, ou contadores locais agregados (muda o rótulo de privacidade).
2. Entrada: "Jogos rápidos" na tela inicial ou hub próprio.
3. Ranking da Forca em passa o celular.
4. Lista de países: Taiwan entra; Palestina, Kosovo e Vaticano ficam fora (AUDITORIA_BANDEIRAS.md, 3.4). Confirmar.
5. Ordem de entrega. Sugestão: Qual bandeira? → Forca Brasileira → Qual o filme? → Qual é a marca? (2.3.0, só texto).
6. Dica da Forca: paga, −20 (este documento), ou grátis após 3 erros (`data/forca-regras.md`). Escolher antes da implementação.
7. Filme: linhas acumuladas ou substituídas, ou seja, se a linha 2 contém a 1 (AUDITORIA_FILMES.md, decisão 2).
8. Logos: pistas que descrevem o logotipo ("o emblema é...") ficam ou saem (AUDITORIA_LOGOS.md, seção 4).
9. Bandeiras: `alternativas` como pool preferido dos distratores (seção 0). Confirmar com a checagem visual dos pares.

## Definição de pronto (cada jogo)
- Um CTA principal por tela. Nenhum emoji de sistema na UI (a exceção do filme está descrita).
- Contraste AA, alvos de 44 pt e layout testado em 360 pt.
- Transições de até 280 ms. Reduzir movimento respeitado.
- Dados auditados por dois revisores antes de publicar.
- Recorde local testado em reinício do app e em falha de gravação.
- Dados no esquema único (`ESQUEMA_UNICO.md`) e `tools/roadmap_convert.py` sem erro.
