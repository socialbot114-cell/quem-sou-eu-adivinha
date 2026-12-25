# IA local: 10 formas novas de usar o modelo do aparelho

Status: 2026-12-25, branch `release/2.5.0` (worktree `quem-sou-eu-apoio`). Este arquivo não foi commitado. É um documento de ideias: nada daqui está implementado. A IA no aparelho está fora do escopo da 2.5.0 (`PLANO_2.5.0.md`), então o ranking é para a 2.6.0.

Fontes lidas: `docs/PLANO_IA_LOCAL.md` (ver nota na seção 1), `iosApp/Sources/AI/`, `docs/roadmap-2.3.0/PLANO_2.3.0.md`, `docs/roadmap-2.5.0/` (PLANO e ideias, para não repetir F1.x, F2.x, F6.x) e o código de `SubGame/`, `Spy/`, `Geo/`, `Flags/`, `Brands/`, `Movies/`, `GameEngine/` e `Views/GameViews.swift`.

## 1. O que a IA já faz hoje

| Recurso | Onde está | Estado | Sem IA |
|---|---|---|---|
| Narrador com tom (Calmo, Zoeiro, Sério) | `SubGameNarrator`, chamado em `FlagsGameView`, `BrandsGameView` e `MoviesGameView` (acerto e erro) | Ligado. A Forca não chama o narrador. | Texto canônico da rodada. As frases por tom de `SubGameNarratorFallbacks` não têm chamada. |
| Reescrita de dica (Onde Estou?) | `GeoGameView`, `GameAI.rephrase` | Ligado | Texto original |
| Reescrita de pista (Impostor) | `SpyGame`, `GameAI.rephrase` | Ligado | Texto original |
| Impostor: escolha de pista, reação, resposta a pergunta, reação ao texto digitado, pergunta de bot, defesa | `SpyGame`, `SpyGameView`, `GameAI` | Ligado | Textos prontos do Impostor |
| Resposta em palavras (clássico) | `GameViews`, `GameAI.interpretAnswer` | Ligado | Botões de resposta |
| Dica reescrita após erro | `SubGameHintTailor` | Sem chamada | Não se aplica |
| Curiosidade reescrita | `SubGameCuriosity` | Sem chamada | Não se aplica |
| Near-miss ("faltou uma letra") | `NearMiss` (Levenshtein, sem IA), usado só por `MoviesEngine` | Ligado em Filmes | Não usa IA |

Correções ao que se dizia antes:

- **Near-miss não é IA.** É a distância de Levenshtein de `NearMiss.swift`: um erro em resposta de 5 a 8 letras, dois em 9 ou mais, sem acento e sem caixa. O item 22 do 2.3.0 está como "adiado", mas a regra já existe no código do 2.5.0, só em Filmes.
- **`PLANO_IA_LOCAL.md` está desatualizado e fora deste worktree.** O arquivo está em `/home/richard/Documentos/play store/quem sou eu ?/docs/PLANO_IA_LOCAL.md`, sem rastreamento. Diz que só `interpretAnswer` e `rephrase` estão ligados. No código, o Impostor também chama `pickClue`, `reaction` e `answerQuestion`, e há ainda `userReaction`, `defense` e `botQuestion`.
- **O tom não vale para a Forca.** O plano 2.3.0 diz que vale, mas a Forca não chama o narrador.
- **Dica após erro (item 19 do 2.3.0)** está como adiada, mas `SubGameHintTailor` já existe sem chamada. Serve de base para a ideia 4.

Regras que valem para todas as ideias (herdadas de `GameAI` e `SubGameAIClient`):

- A IA não decide o que é certo, pontua, vota, escolhe o local nem altera o motor. Ela recebe só o que o motor já validou e devolve texto ou uma escolha entre opções fechadas.
- Toda saída passa por `AITextRules.clean` e `SubGameAIClient.validated`. Número ou nome próprio que não estava na entrada é descartado. Escolhas usam `@Generable` com opções fechadas, no padrão de `AIAnswerChoice`.
- Limite de 4 s, sessão nova por chamada, sem histórico entre chamadas e sem log de prompt ou resposta.
- `isAvailable` exige iOS 26, Apple Intelligence e modelo pronto. O app segue com deployment em iOS 17, então todo caminho novo precisa de fallback.
- O código de IA ainda não foi compilado no Xcode (`PLANO_IA_LOCAL.md`). Nenhuma ideia abaixo deve ir para release antes disso.

## 2. As 10 formas

### 1. Onboarding: prévia do narrador por tom

- **Etapa:** onboarding (`OnboardingFlowView`, usado em `RootView`).
- **O que a IA faz:** ao tocar num tom (Calmo, Zoeiro ou Sério), gera uma frase de início de partida nesse tom. A frase não cita rodada, resposta nem nome.
- **Entrada e saída:** entrada = tom, evento "início de partida" e nome do jogo. Saída = uma frase de até 12 palavras, validada por `SubGameAIClient.validated`.
- **Fallback sem IA:** `SubGameNarratorFallbacks.phrase(for: .start, tone:, seed:)`, que já tem quatro frases por tom. A prévia mostra a frase pronta e a legenda "Frases prontas neste aparelho".
- **Risco e mitigação:** frase fora do tom ou com nome de marca. A entrada não traz nenhum nome de rodada; `introducesNewFact` barra nomes novos; auditar 30 frases por tom num aparelho real.
- **Privacidade:** nada sai do aparelho. O tom escolhido já fica em UserDefaults.
- **Esforço e impacto:** P · 3.
- **Pré-requisito:** F2.15 (ligar as frases prontas por tom). Sem ela, o tom não muda nada quando a IA está desligada.

### 2. Escolha do modo: atalho por frase livre

- **Etapa:** escolha do modo (aba Jogar).
- **O que a IA faz:** transforma uma frase curta ("quero algo de cinema para a família") num dos modos da lista, ou em nenhum.
- **Entrada e saída:** entrada = até 80 caracteres e a lista fechada de modos, com nome e uma linha de descrição. Saída = um identificador de modo ou `none`, por enum.
- **Fallback sem IA:** o campo some e a lista de modos segue igual. Como opção, um mapa de palavras-chave ("filme", "marca", "bandeira", "forca"), sem IA e fácil de testar.
- **Risco e mitigação:** modo errado. O app nunca abre o jogo direto: mostra "Abrir Filmes?" com confirmação. Identificador fora da lista vira `none`.
- **Privacidade:** o texto existe só durante a sessão, sem gravação e sem envio.
- **Esforço e impacto:** M · 2. Ganho pequeno, porque a lista de modos já é curta.

### 3. Durante a rodada: confirmar a resposta que derrubou o líder

- **Etapa:** durante a rodada, no Quem Sou Eu? clássico (motor de perguntas).
- **O que a IA faz:** escreve a pergunta de confirmação em linguagem natural, citando a resposta dada: "Você disse que ele não joga futebol. Tem certeza?".
- **Gatilho (motor, sem IA):** uma resposta firme (sim ou não) faz o líder cair de `GuessPolicy.confidenceThreshold` (0,60) para abaixo de `extensionConfidence` (0,35). O motor não muda nenhuma resposta; só pede confirmação.
- **Entrada e saída:** entrada = texto da pergunta, resposta dada e tom. Saída = frase de até 20 palavras, terminada em "?", validada com `validated(raw, sources: [texto, resposta])`.
- **Fallback sem IA:** texto fixo "Você respondeu «{resposta}» a esta pergunta. Quer confirmar?", com os botões Manter e Mudar. Manter é o padrão.
- **Risco e mitigação:** confirmação demais, que irrita. Limitar a uma por partida (ou uma a cada quatro perguntas) e medir a taxa de disparo no simulador antes de liberar. Vazamento do personagem: a frase cita só o atributo que o jogador acabou de responder.
- **Privacidade:** nada sai do aparelho.
- **Esforço e impacto:** M · 4. O ganho vem do gatilho do motor, não da IA. O benchmark 1.4.1 citado no backlog dá acerto final perto de 67% no modo Todos com 10% de erros, o que deixa margem. O simulador mede a taxa de disparo, mas não o efeito real: o jogador real não é o modelo de erro do simulador.
- **Relação com o backlog:** complementa F2.7 (editar qualquer resposta) e F2.9 (por que o palpite errou). Aqui o gatilho acontece durante a partida.

### 4. Dica: pergunta-dica no lugar do texto pronto

- **Etapa:** dica (Forca, Bandeiras, Filmes, Onde Estou? e Impostor).
- **O que a IA faz:** reescreve a dica canônica como pergunta que aponta a mesma direção, sem dizer a resposta. Exemplo: "país com uma estrela no centro da bandeira" vira "Essa bandeira tem uma estrela no centro?".
- **Entrada e saída:** entrada = dica canônica e nome do jogo. Saída = pergunta de até 15 palavras, terminada em "?".
- **Fallback sem IA:** a dica canônica, como hoje.
- **Risco e mitigação:** pergunta que distorce a dica ou que cita a resposta com outra palavra. A pergunta só pode usar palavras da dica original; `AITextRules.mentions` contra a resposta e os aliases, por palavra inteira (antes, corrigir a comparação por substring, F2.18); auditar 50 saídas por modo; a dica original segue acessível com um toque.
- **Privacidade:** nada sai do aparelho.
- **Esforço e impacto:** P · 3.
- **Relação com o backlog:** é a forma em pergunta de `SubGameHintTailor`, que não tem chamada, e usa o mesmo validador.

### 5. Após erro: quente ou frio pelo que a rodada já mostrou

- **Etapa:** após erro (Filmes e Marcas).
- **O que a IA faz:** escreve a frase de retorno ao palpite errado, como "Esse chute é do mesmo gênero da pista, mas não é ele".
- **Motor (sem IA):** compara o palpite com a resposta só nos atributos que a rodada já mostrou (gênero e década nas dicas de Filmes; setor de Marcas, se a pista o revelar). Devolve três booleanos. Nenhum atributo novo aparece.
- **Entrada e saída:** entrada = os booleanos e o tom. Saída = frase de até 15 palavras, sem número nem nome novo.
- **Fallback sem IA:** a frase pronta de cada combinação de booleanos.
- **Risco e mitigação:** tira desafio e deixa as dicas pagas redundantes. Testar com as estatísticas locais (`SubGameStats`) antes de liberar; se o ganho for pequeno, deixar desligado.
- **Privacidade:** nada sai do aparelho.
- **Esforço e impacto:** P · 2. Uso fraco de IA: a comparação é determinística e a IA só troca o tom. Um texto pronto basta.

### 6. Resultado: resumo da partida com números validados

- **Etapa:** resultado (`SubGameResultView` e o cartão do clássico).
- **O que a IA faz:** escreve uma ou duas frases sobre a partida, com o desempenho e, se houver, a categoria com mais erros. Exemplo: "Você acertou 7 de 10 e fez 580 pontos. Marcas de carro foram o ponto fraco."
- **Entrada e saída:** entrada = acertos, rodadas, pontos, melhor sequência e a categoria com mais erros (só com três ou mais rodadas nela). Saída = texto de até 40 palavras.
- **Fallback sem IA:** "Você acertou {a} de {n} rodadas e fez {p} pontos.", que é o texto de hoje.
- **Risco e mitigação:** número inventado ou tendência com pouca amostra. Todo número da frase precisa estar na entrada (`introducesNewFact`); categoria só com três ou mais rodadas; a frase não julga o jogador ("você é ótimo em...").
- **Privacidade:** usa só contadores que já existem em `SubGameStats`, na memória.
- **Esforço e impacto:** M · 3. É a versão validada do item 26 do 2.3.0 (resumo em duas frases, adiado).

### 7. Retenção: revisão espaçada com frase de memória

- **Etapa:** retenção (aba Revisão, item 62 do 2.3.0 e QA 17).
- **O que a IA faz:** escreve uma frase curta que ajuda a lembrar um item errado, usando só o texto curado dele (pistas e curiosidade). A frase liga uma pista curada à resposta correta.
- **Motor (sem IA):** decide quais itens voltam e quando, com intervalos fixos (por exemplo, 1, 3 e 7 dias) pelo dia de Brasília (`ProgressRules.brasilia()`). Os erros já são guardados pelo progresso (`maxMistakes`).
- **Entrada e saída:** entrada = resposta correta, pistas curadas e curiosidade, se houver. Saída = uma frase de até 20 palavras que contém o nome correto exatamente e nenhum número ou nome fora da entrada.
- **Fallback sem IA:** a pista original e a resposta, como na tela de revisão atual.
- **Risco e mitigação:** associação falsa que parece verdadeira. A frase usa só termos do texto curado (sobreposição mínima de palavras); revisar a 100 frases geradas antes de liberar o recurso; sem o recurso em itens sem pistas ou curiosidade suficientes.
- **Privacidade:** o histórico de erros continua só no aparelho.
- **Esforço e impacto:** M · 3. Depende da aba Revisão, que ainda está em construção.

### 8. Revisão de conteúdo: pré-auditoria local dos CSVs

- **Etapa:** revisão de conteúdo, antes de publicar.
- **O que a IA faz:** lê cada linha de `docs/roadmap-2.3.0/revisao-humana/*.csv` (1.020 linhas; colunas como `id,texto,resposta,dica,ok?`) e marca suspeitas: dica que parafraseia a resposta, dica que não bate com a resposta, pista ambígua. Põe a fila em ordem de risco. Não preenche `ok?`.
- **Entrada e saída:** entrada = uma linha por vez. Saída = uma categoria fechada (`parafrase_da_resposta`, `fato_suspeito`, `ambigua`, `sem_problema`) e um motivo curto, validados por enum.
- **Fallback sem IA:** a fila sai só com as checagens determinísticas de `validate_subgames.py`, que já barram título e palavra da resposta na dica. A auditoria segue manual.
- **Risco e mitigação:** falso negativo, em que a IA marca `sem_problema` numa linha errada. `sem_problema` nunca fecha uma linha; auditar 100 linhas por humano para medir a taxa de acerto antes de confiar na ordem da fila; a checagem de fatos continua com o JERV, que já existe.
- **Privacidade:** roda no Mac do desenvolvedor, sem rede e sem API. Os CSVs não saem da máquina.
- **Esforço e impacto:** M · 4. Ataca o gargalo que o 2.5.0 aponta: Filmes com 0 de 150 e Marcas com 0 de 100 itens revisados.
- **Relação com o backlog:** diferente de F1.17, que trata dos relatos de jogadores. A ferramenta precisa ser de linha de comando em Swift, porque o framework é Swift. Confirmar que o framework está disponível no macOS 26 antes de planejar.

### 9. Acessibilidade: linguagem simples sob demanda

- **Etapa:** acessibilidade (pergunta, pista e dica).
- **O que a IA faz:** ao tocar em "Versão simples", reescreve o texto em frases curtas, mantendo o mesmo atributo.
- **Entrada e saída:** entrada = texto original e os números e nomes que precisam permanecer. Saída = uma a duas frases de até 20 palavras.
- **Validação:** `validated` (uma frase, sem número ou nome novo), todos os números do original presentes e nenhum termo da resposta, por palavra inteira.
- **Fallback sem IA:** a versão curada de F6-20, quando existir; se não, o texto original com a legenda "Versão simples indisponível neste aparelho".
- **Risco e mitigação:** perda de precisão ("nasceu antes de 1990" virar "nasceu há muito tempo"). Números são obrigatórios; testar 50 pares por atributo; ativar só nos atributos auditados.
- **Privacidade:** nada sai do aparelho.
- **Esforço e impacto:** M · 3. É a ponte em tempo real para F6-20, que é curada e tem esforço G. A curadoria continua sendo a base de qualidade.
- **VoiceOver:** o botão tem rótulo, e o texto simples é lido normalmente.

### 10. Geração e validação de pacotes: candidatos a partir de fonte fornecida

- **Etapa:** geração e validação de pacotes (lado do desenvolvedor; novos lotes de Marcas, Filmes, estados etc.).
- **O que a IA faz:** a partir de um documento-fonte que o desenvolvedor cola (ficha pública ou lista oficial), gera linhas no esquema do banco: pistas, dica e aliases.
- **Entrada e saída:** entrada = trecho da fonte e o esquema. Saída = estrutura via `@Generable`, nunca texto livre.
- **Validação em duas camadas:** (1) determinística: esquema, aliases repetidos, resposta na dica, níveis; (2) a IA confere cada fato com a fonte e marca "sem suporte". Depois, JERV e revisão humana. Nada entra no banco sem `ok?`.
- **Fallback sem IA:** o gerador não roda e o lote segue pelo processo atual (escrita manual ou pipeline JERV).
- **Risco e mitigação:** fato plausível e falso. O modelo tem cerca de 3 bilhões de parâmetros e não é fonte de conhecimento. Nunca gerar de memória, só a partir da fonte. A checagem da própria IA é fraca, então a decisão final fica com o JERV e com uma pessoa.
- **Privacidade:** roda no Mac; as fontes são públicas; nenhum dado de jogador está envolvido.
- **Esforço e impacto:** G · 3.
- **Relação com o backlog:** item 25 do 2.3.0 (adiado), F1.5, F1.9, F1.15 e F1.16.

## 3. Ranking recomendado para a 2.6.0

Os três primeiros:

1. **Ideia 8, pré-auditoria local dos CSVs** (M, impacto 4). Roda no Mac, não muda o app e não depende de iOS 26 nos aparelhos dos jogadores. Ataca a fila de 1.020 linhas sem revisão humana. Condição: medir a taxa de acerto numa amostra de 100 linhas antes de usar a ordem da fila.
2. **Ideia 3, confirmar a resposta que derrubou o líder** (M, impacto 4). Ataca a maior perda medida no motor. O ganho é do gatilho, e a IA só escreve a frase. Condição: calibrar o gatilho e a frequência no simulador e testar com pessoas antes de liberar.
3. **Ideia 9, linguagem simples sob demanda** (M, impacto 3). Acessibilidade com fallback claro e validação já existente. Condição: começar pelos atributos auditados de F6-20.

Depois, nesta ordem: ideia 1 (P, depois de F2.15), ideia 4 (P), ideia 6 (M) e ideia 7 (M, depois da aba Revisão). Ficam de fora as ideias 2, 5 e 10: ganho pequeno (2 e 5) ou falta de fonte confiável (10).

## 4. Limites deste documento

- Nenhuma ideia foi testada em aparelho, e o código de IA ainda não foi compilado.
- Os impactos são estimativas, sem métrica de jogo. Medir com o simulador e com a amostra humana antes de decidir.
- A disponibilidade do framework no macOS 26 (ideia 8) ainda não foi confirmada.
