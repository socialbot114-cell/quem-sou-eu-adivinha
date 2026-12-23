# Roadmap 2.2.0: ondas, escopo, dados e auditoria

Status em 2026-12-22. Pasta `docs/roadmap-2.2.0/` sem commit. Regras de jogo: `SPECS.md`. Plano técnico: `PLANO_TECNICO.md`. Esquema: `ESQUEMA_UNICO.md`. Conversor: `python3 -I docs/roadmap-2.2.0/tools/roadmap_convert.py` (passa sem erros, sem avisos).

## 1. Ondas

| Onda | Jogos | Escopo | Gate para publicar |
|---|---|---|---|
| **2.2.0** | Qual bandeira? e Forca Brasileira | Núcleo `SubGame`; bandeiras solo; Forca solo e passa o celular; 2 cartões novos na Home | Conversor sem erro; auditoria humana de 100% das bandeiras e palavras; testes; capturas; TestFlight |
| **2.3.0** | Qual o filme? e Qual é a marca? | Filme solo e passa o celular; Marca só com texto (4 pistas, sem imagem) | Auditoria de 100% dos títulos e anos e de 20% das pistas de filmes e marcas; parecer de direitos sobre nomes de marca (tarefa 24) |
| **2.4.0** (sugerida) | Passa o celular em Bandeiras e Filme; Qual a logo? (imagem) | Lobby compartilhado; logos em imagem só com licença por marca ou arte vetorial própria | Licença verificada por marca; IPA medido |

## 2. Escopo fechado (SPECS, seção 0 e seções 1 a 4)

- **Comum:** rodada vale até 100; acerto nunca abaixo de 10; erro e pista têm custo fixo; rodada perdida ou pulada vale 0. Bandeiras e Logos: sempre 4 opções.
- **Bandeiras:** 10 rodadas (máx. 1.000). Pistas: 3 dicas (dica 1 grátis) e primeira letra. Pontuação: 100 − 25 × erros − 15 (dica 2) − 15 (dica 3) − 20 (letra). Níveis por rodada: 1-3 nível 1; 4-7 nível 2; 8-10 nível 3.
- **Forca:** 4 a 12 letras, sem espaço nem hífen. Solo: 5 palavras em 5 categorias, níveis 1, 1, 2, 2, 3 (máx. 500). Pontuação: 100 − 12 × erros − 20 (dica) − 15 (letra). Palavra do dia: (k × 311) mod 650, com k = dias desde 2026-01-01 em Brasília, sobre `build/forca.json` ordenado por `id`. SHA-256 removido.
- **Filme:** 8 rodadas (máx. 800). 3 linhas de emoji (3-4, 4-5 e 5-6 emojis) e pistas de gênero e década. Pontuação: 100 − 20 × erros − 10 por linha extra − 15 − 15.
- **Marca (2.3.0):** 10 rodadas (máx. 1.000). Pista 1 grátis; pistas 2 a 4 a −15 cada; letra −20. Pontuação: 100 − 25 × erros − 15 por pista paga − 20.

## 3. Dados prontos (build sem erros)

| Jogo | Itens | Níveis 1 / 2 / 3 | Situação |
|---|---|---|---|
| Bandeiras | 120 | 40 / 50 / 30 | Capital e cores em `extras`. Cinco capitais com ressalva em `extras.dica`. Meta de 193 (ONU) aberta. |
| Forca | 650 | 195 / 295 / 160 | 10 categorias de 65. Nenhuma dica contém a palavra nem trecho de 5 letras. |
| Filme | 150 | 60 / 65 / 25 | Todas as linhas dentro das faixas. Anos de 148 títulos só de memória. |
| Marca | 100 | 42 / 47 / 11 | 4 pistas cada. Sem cor nem imagem. Fatos parcialmente conferidos. |

## 4. Riscos

1. **Dados de memória.** Anos, fatos de marcas, capitais e cores não têm fonte completa. O simulador não mostra resposta errada.
2. **Bandeiras abaixo da meta.** 120 de 193 países. Só 2 ou 3 similares por país, e 34 países não têm similar do mesmo nível: o motor completa com o continente.
3. **Marca.** Só 11 de nível 3 para as rodadas 8 a 10 (repetição). Cerca de 60 marcas têm pista que descreve o logotipo. Nome de marca em texto ainda precisa de parecer (App Store 5.2.1).
4. **Dica da Forca.** SPECS cobra −20; `data/forca-regras.md` libera grátis após 3 erros. Decidir antes de implementar.
5. **Filme.** Linhas acumuladas ou substituídas não decidido. Emojis sem apresentação padrão (🏙, 🏛, 🏚) podem mudar no aparelho. Só um revisor (SPECS pede dois).
6. **Operação.** A pasta é untracked. `build/` precisa ser regerado a cada mudança em `data/`. CI e TestFlight: a memória registra bloqueio por cobrança do GitHub.
7. **Base.** Confirmar na App Store Connect o último build enviado antes de criar a 2.2.0 (PLANO, tarefa 1).

## 5. Checklist de auditoria humana antes de publicar

- [ ] **Bandeiras:** nome, continente, nível e capital dos 120 países; cores; as 5 ressalvas; 3 dicas (fatos listados em `data/AUDITORIA_BANDEIRAS.md`, 3.6); pares de similares contra os SVG; Taiwan dentro, Palestina, Kosovo e Vaticano fora.
- [ ] **Forca:** 650 palavras com um único sentido (ex.: "manga"); acentos e ç; nível de cada palavra; dicas sem a palavra; categorias.
- [ ] **Filmes:** anos de 148 títulos (IMDb ou Adorocinema); linhas de emoji inequívocas e testadas no aparelho; aliases; segunda revisão.
- [ ] **Marcas:** fatos sem fonte (`AUDITORIA_LOGOS.md`, seção 5); pistas que descrevem logotipo; parecer de direitos (tarefa 24).
- [ ] **Decisões:** itens em aberto do SPECS (1 a 9) fechados e refletidos nos docs.
- [ ] **Técnico:** conversor sem erro; `build/` copiado para `Resources/SubGames` só depois da auditoria; VoiceOver e Dynamic Type testados.

## 6. Tarefas por dono (PLANO, seção 12)

| Dono | Área | Tarefas | Estado |
|---|---|---|---|
| A | Dados, conversor e auditoria | 5, 6, 7, 15, 19, 21, 25, 28 | Dados prontos (5, 6, 19, 21). Conversor pronto; `validate_subgames.py` pendente (7). Auditorias 15 e 25 pendentes. 28 depende de licença. |
| B | Núcleo `SubGame` | 2, 3, 4, 27 | Pendente (código Swift, fora deste passo) |
| C | Bandeiras e Filme | 8, 9, 20 | Pendente |
| D | Forca e Marca | 10, 11, 22 | Pendente |
| E | Integração (`RootView`, `GameViews`, `project.yml`) | 12, 13, 14, 23, 29 | Pendente. Só E edita esses arquivos. |
| F | CI, capturas, release e App Store | 1, 16, 17, 18, 24, 26, 30 | Pendente. CI e TestFlight dependem da cobrança do GitHub. |
