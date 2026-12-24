# Plano 2.3.0: 4 frentes da lista de 100 ideias

Status: 2026-12-24, branch `release/2.3.0` (worktree `quem-sou-eu-apoio`). Este arquivo não foi commitado.
Fonte: a lista de 100 ideias em 6 frentes (sessão de 2026-12-24). Este plano cobre as frentes 2, 4, 5 e 6 (itens 18-34, 52-68, 69-84 e 85-100). Itens fora dessas faixas não entram nesta versão.

Legenda:
- **Feito**: está no código deste worktree e tem como conferir.
- **Parcial**: existe uma parte; o motivo diz o que falta.
- **Adiado**: não entra na 2.3.0; o motivo diz por quê.

Status confere com o código e os testes deste worktree, não com a descrição da ideia. "QA n" aponta para `docs/roadmap-2.3.0/QA_2.3.0.md`.

## Resumo

| Frente | Itens | Feito | Parcial | Adiado |
|---|---|---|---|---|
| 1. IA no aparelho (18-34) | 17 | 2 | 2 | 13 |
| 2. Retenção e progressão (52-68) | 17 | 1 | 11 | 5 |
| 3. Design, UX e acessibilidade (69-84) | 16 | 0 | 8 | 8 |
| 4. Produto, qualidade e crescimento (85-100) | 16 | 3 | 8 | 5 |
| **Total** | **66** | **6** | **29** | **31** |

Dez dos 29 parciais dependem das abas do Progresso (Estatísticas, Conquistas, Mapa, Missões e Revisão), que outro agente está construindo neste mesmo branch. A regra de progresso já existe em `Progress2/ProgressRules.swift`, mas a tela ainda precisa ser validada no iPhone.

Pendências que não cabem numa linha da tabela:
- Uma rodada de Qual bandeira? não aparece no Progresso: a partida só grava ao fim das 10 rodadas (`FlagsGameView.nextRound`). É o comportamento que o QA 22 precisa registrar e decidir antes da loja.
- O tom do narrador vale só para os sub-jogos (Bandeiras e Forca). Impostor e Onde Estou? usam outras falas.
- Auditoria humana das 4 bases: 1.020 linhas em `docs/roadmap-2.3.0/revisao-humana/`, nenhuma marcada ainda.

## Frente 1: IA no aparelho (18-34)

| # | Ideia | Status | Motivo / próximo passo |
|---|---|---|---|
| 18 | ★ Narrador com personalidade (calmo, zoeiro ou sério) | Parcial | Tom Calmo, Zoeiro e Sério existe em `SubGameAIPrefs` e nos Ajustes, mas só para Bandeiras e Forca. Estender ao Impostor e ao Onde Estou? depois. |
| 19 | ★ Dica sob medida, reescrita pelo erro | Adiado | Reescrever a dica exige checar a saída da IA contra spoiler. Sem essa checagem, não entra. |
| 20 | Explicação pós-resposta (curiosidade curta) | Adiado | Precisa de um campo de curiosidade curado por item. O banco de bandeiras e de forca não tem esse campo. |
| 21 | Resposta digitada interpretada | Adiado | Texto livre com IA exige corrigir respostas e teste de regressão. Fica para 2.4.0. |
| 22 | Quase certo ("faltou uma letra") | Adiado | Só a Forca dá feedback por letra. Nos outros modos falta a noção de "quase" sem entregar a resposta. |
| 23 | Bots do Impostor com memória entre partidas | Adiado | Exige guardar histórico entre partidas, persistência nova. |
| 24 | Bots com estilos (tímido, acusador, palhaço) | Parcial | Os bots já têm tom próprio (`ReactionTone` em `SpyGame`). Os estilos nomeados não existem. |
| 25 | Gerar pistas novas validadas pelo motor | Adiado | Cada pista gerada precisa de auditoria humana. Depende do item 85. |
| 26 | Resumo da partida em duas frases | Adiado | Texto gerado sem tela de resumo. Fora do escopo de 2.3.0. |
| 27 | Apelidos engraçados no passa o celular | Adiado | Baixa prioridade; não muda a jogabilidade. |
| 28 | Narração da rodada final com suspense | Adiado | Depende de ampliar as frases de reserva por evento (`SubGameNarratorFallbacks`). |
| 29 | Dificuldade por tom (linguagem conforme a idade) | Adiado | Classificação de conteúdo por idade exige revisão própria antes da loja. |
| 30 | Corretor de dica ruim no Impostor | Adiado | Depende de IA em texto livre (item 21). |
| 31 | Cache e pré-geração das falas | Feito | O texto canônico sai na hora e a IA só o substitui se chegar a tempo (`FlagsGameView`). Não há cache em disco. |
| 32 | Modo sem IA com fallback bonito | Feito | Chave "Usar IA no aparelho" e frases prontas quando a IA não está disponível (`SubGameNarratorFallbacks`). QA 8 e 9. |
| 33 | Pergunta "por quê?" depois do acerto | Adiado | Mesma dependência da curiosidade curada (item 20). |
| 34 | Sugestão do próximo jogo pelo histórico | Adiado | Precisa de histórico por jogo. Sai junto com a aba Estatísticas (item 53), em 2.4.0. |

## Frente 2: retenção e progresso (52-68)

| # | Ideia | Status | Motivo / próximo passo |
|---|---|---|---|
| 52 | ★ Desafio diário por jogo, com sequência | Parcial | A Palavra do dia existe (`DailyChallengeCard`). A sequência de dias já está em `ProgressRules.currentStreak`, mas o desafio ainda não é por jogo. |
| 53 | ★ Estatísticas locais por jogo | Parcial | `SubGameStats` grava cada partida. A aba Estatísticas está em construção. QA 13. |
| 54 | Conquistas com cartões colecionáveis | Parcial | Aba Conquistas em construção. Regras de XP prontas em `ProgressRules`. QA 14. |
| 55 | Níveis e títulos (Curioso, Detetive, Mestre) | Parcial | `level(forXP:)` e `title(forLevel:)` existem em `ProgressRules`. Falta mostrar na tela. |
| 56 | Álbum de bandeiras desbloqueável | Adiado | Depende de conquistas por país (item 54) e de arte por bandeira. Fica para 2.4.0. |
| 57 | Mapa-múndi de progresso | Parcial | Aba Mapa em construção. A pintura por país não aparece no código. QA 15. |
| 58 | Missões semanais | Parcial | `ProgressRules` define as missões da semana (`flagHits`, `movieHits`). Aba Missões em construção. QA 16. |
| 59 | Calendário de sequência com folga | Parcial | A folga já está em `ProgressRules` (`isGraceAvailable`, `applyPlay`). Falta a tela. |
| 60 | Lembrete local opcional | Feito | "Lembrete diário" com horário nos Ajustes. Depende da permissão de notificação. QA 12. |
| 61 | Modo treino sem pontuação | Adiado | Mexe na pontuação de todos os modos. Fica para depois da auditoria de dados. |
| 62 | Revisão dos erros | Parcial | Aba Revisão em construção. QA 17. |
| 63 | Dificuldade adaptativa por jogo | Adiado | Ajustar níveis exige recalibrar o motor (`scripts/simulate_motor.py`). Não dá para validar sem simulador iOS. |
| 64 | Temporadas: Copa, Carnaval, Festa Junina | Parcial | Temporadas definidas em `ProgressRules` (Carnaval, Festa Junina, Copa e Natal). Sem tela própria confirmada. |
| 65 | Selos sazonais por data | Parcial | `seasonKey` e `activeSeasonKeys` prontos. Falta mostrar o selo. |
| 66 | Coleção de personagens descobertos | Parcial | A aba Coleção (troféu) existe na barra. Falta confirmar se mostra personagens descobertos. |
| 67 | Retomar partida de onde parou | Adiado | Exige salvar o estado de cada modo. Só o Clássico salva partida ("Sair e salvar"). |
| 68 | Resumo semanal no app | Adiado | Depende das missões semanais (item 58) e da aba Estatísticas. |

## Frente 3: design, UX e acessibilidade (69-84)

| # | Ideia | Status | Motivo / próximo passo |
|---|---|---|---|
| 69 | ★ Barra inferior fixa igual em todos os modos | Parcial | Onde Estou? (2.1.0) e Qual bandeira? e Forca (2.2.0) já têm barra fixa. Falta conferir os outros modos. |
| 70 | ★ Teclas e alvos de pelo menos 44 pt | Parcial | Sem auditoria automática. As teclas da Forca estão em 4x7 (2.2.0). Medir com o Accessibility Inspector. |
| 71 | VoiceOver completo em cada tela nova | Parcial | Ordem de leitura corrigida na 1.4.2 e identificadores nas telas novas. Verificação no aparelho: QA 25 e 26. |
| 72 | Dynamic Type até o maior tamanho | Parcial | `dynamicTypeSize` aparece em 2 arquivos. Verificar no aparelho: QA 27. |
| 73 | Modo daltônico (✓ e ✗ além da cor) | Adiado | Exige símbolo de certo e errado em todos os modos. Fica para 2.4.0. |
| 74 | Reduzir movimento em todas as animações | Parcial | 15 arquivos já checam Reduzir Movimento. Não confirmado em todas as animações. QA 28. |
| 75 | Háptico por evento (acerto, erro, pista, vitória) | Parcial | Háptico existe em 10 arquivos, e a Vibração liga e desliga. O mapeamento por evento não foi revisado. QA 11. |
| 76 | Revelação animada da resposta | Adiado | Animação nova nas bandeiras. Depende do item 74 para respeitar Reduzir Movimento. |
| 77 | Celebração contida só na vitória | Adiado | Não há critério de "vitória" definido para todos os modos. |
| 78 | Tema claro refinado | Adiado | O app é escuro por padrão (`DS.Color.bgImmersive`). Tema claro é trabalho de design. QA 30 só confere contraste. |
| 79 | Ícone alternativo e temas sazonais | Adiado | Exige assets e a configuração de ícone alternativo no Info.plist. Não há assets prontos. |
| 80 | Onboarding de 3 telas com jogo de exemplo | Parcial | O onboarding tem 2 telas e não tem jogo de exemplo. QA 1 a 4. |
| 81 | Estados vazios bonitos e úteis | Adiado | Exige desenho por tela. Fica para 2.4.0. |
| 82 | Tela de resultado padrão em todos os jogos | Parcial | `SubGameResultView` padroniza Bandeiras e Forca. Impostor, Onde Estou? e Clássico têm telas próprias. |
| 83 | Transições de até 280 ms, mesma curva | Adiado | Sem medição. Revisar todas as animações de uma vez, fora do escopo de 2.3.0. |
| 84 | Widget da palavra do dia | Adiado | Exige um target WidgetKit novo no `project.yml`, com App Group e assinatura. Fica para 2.4.0. |

## Frente 4: produto, qualidade e crescimento (85-100)

| # | Ideia | Status | Motivo / próximo passo |
|---|---|---|---|
| 85 | ★ Auditoria humana dos dados antes de cada publicação | Parcial | `scripts/review_sheet.py` gerou 1.020 linhas em 4 CSVs (`docs/roadmap-2.3.0/revisao-humana/`), com a coluna `ok?` vazia. A auditoria ainda não foi feita. |
| 86 | ★ Teste automático de dados no CI | Feito | `validate_subgames.py` roda no `ios.yml`. Nesta versão ganhou a mensagem explícita de alias duplicado entre itens (a checagem já existia), o erro de palavra da resposta na dica (filmes e bandeiras) e o aviso de níveis desbalanceados (hoje, Logos com 11% no nível 3). |
| 87 | Relatar resposta errada, salvo local e exportável | Parcial | Botão `report-answer` (`AnswerReportButton`) e exportação em Ajustes existem. Falta testar no iPhone. QA 24. |
| 88 | Pacote de conteúdo atualizável assinado | Adiado | Exige servidor, assinatura e revisão de conteúdo. O app é offline por decisão. |
| 89 | Prints novos da App Store com os modos novos | Parcial | Checklist de 10 prints em `store-kit/RELEASE_2.3.0.md`. Os prints dependem de rodar `ios-screenshots.yml`. |
| 90 | Vídeo de pré-visualização da App Store | Adiado | Exige roteiro final e teste de conteúdo. Os vídeos de fluxo já são gravados no CI (item 97). |
| 91 | Textos da loja por palavra-chave | Parcial | As palavras-chave saíram na 2.2.0. A 2.3.0 ainda não tem a seção (b) de palavras-chave. |
| 92 | Localização para inglês e espanhol | Adiado | `Product/L10n.swift` existe, mas o conteúdo dos jogos (mais de 1.000 itens) não foi traduzido nem revisado. |
| 93 | Medir o tamanho do app em cada build, com limite | Parcial | Passo "Measure app size" no `ios.yml` grava o tamanho no summary. Sem base em `scripts/size_budget.json`, ainda não há limite. |
| 94 | Apoio opcional sem anúncios | Parcial | "Pagar um café" (StoreKit, produto `…apoio.cafe2`) está no código. O produto de consumo precisa existir no App Store Connect. O pacote de conteúdo extra não existe. |
| 95 | Privacidade: "nada sai do aparelho" | Feito | Texto de loja nas notas de 2.2.0 e 2.3.0. Conferir com o modo avião (QA 29). |
| 96 | Métricas só da App Store Connect | Feito | Nenhum SDK de métricas no código (busca por Firebase, Mixpanel, Sentry, Amplitude, AppsFlyer e FBSDK sem resultado). |
| 97 | Testes de UI de cada jogo com captura e vídeo no CI | Parcial | `ios-screenshots.yml` grava vídeo dos modos novos e dos fluxos de Onboarding, Ajustes e Progresso. Os modos antigos têm só captura, sem vídeo. |
| 98 | Fluxo de release automatizado | Parcial | `scripts/release_notes.py` gera as notas (texto de loja e git log). O envio ao TestFlight depende do CI; a memória do projeto registra bloqueio por cobrança do GitHub. |
| 99 | Juntar as branches 2.0.0, 2.1.0 e 2.2.0 ao main por PR | Adiado | Decisão de integração do dono do repositório. Este worktree não faz merge. |
| 100 | Programa de testadores no TestFlight | Adiado | Depende de grupo externo no App Store Connect e de formulário. Fica fora do repositório. |
