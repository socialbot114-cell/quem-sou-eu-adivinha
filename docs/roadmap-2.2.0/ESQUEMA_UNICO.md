# Esquema único de dados dos sub-jogos

Status: v1, 2026-12-22, revisado após as auditorias. A estrutura do topo não mudou; mudaram os campos de `extras` e as regras de validação. Vale para Bandeiras, Forca, Filme e Logos.
Origem: `data/*.json` (este documento não altera nenhum deles).
Saída: `build/*.json`, gerada por `tools/roadmap_convert.py` (seção 5).

---

## 1. Item comum

Todo item dos 4 jogos tem estes campos. Nenhum outro campo fica no nível de cima.

| Campo | Tipo | Regra |
|---|---|---|
| `id` | texto | Slug `[a-z0-9]+(-[a-z0-9]+)*`, único no jogo. Derivado da chave da origem (`iso`, `titulo`, `normalizada`, `nome`). Se a chave mudar, o id muda e vira item novo. |
| `nome` | texto | Nome de exibição em PT-BR, único no jogo. |
| `aliases` | lista de texto | Pode ser vazia. São respostas aceitas. Nenhum nome ou alias pode colidir com nome ou alias de outro item, comparando sem acento e sem caixa. |
| `categoria` | texto (slug) | Minúscula, sem acento, sem espaço: `ficcao-cientifica`. O rótulo original fica em `extras.categoria_original`. |
| `nivel` | inteiro 1, 2 ou 3 | 1 mais conhecido e fácil; 3 mais difícil. Vem de `dificuldade`. |
| `pistas` | lista de texto | Ordem de revelação. Texto (Bandeiras, Forca, Logos) ou emoji (Filme). Nunca contém o nome. Quantidade fixa por jogo (seção 3). |
| `alternativas` | lista de id | Distratores de outros itens do mesmo jogo. Sem repetição e sem o próprio id. Pool preferido do motor (Bandeiras), vazia quando o motor sorteia pela `categoria` (Logos) ou não usa (Forca, Filme). |
| `extras` | objeto | Campos específicos do jogo, com nomes originais. O motor comum não lê. Sempre tem `categoria_original`. |

Envelope de cada arquivo:

```json
{"version": 1, "origem": "data/bandeiras.json", "items": [ ... ]}
```

- `version` é 1 neste esquema. Mudança de estrutura incrementa o número. Campos novos em `extras` não mudam a versão.
- `items` mantém a ordem da origem, exceto na Forca, que sai ordenada por `id` (seção 2.2). Quem precisa de ordem estável ordena por `id`.
- UTF-8 sem escape, indentação de 2. Rodar duas vezes com a mesma origem gera o mesmo arquivo.
- Logos também leva `fonte`, copiado de `fonte_dados`, para os créditos.

---

## 2. Mapeamento de cada origem

### 2.1 `data/bandeiras.json` → `build/bandeiras.json` (120 itens)

| Origem | Destino | Transformação |
|---|---|---|
| `iso` | `id` | slug: `BR` vira `br` |
| `nomePt` | `nome` | nenhuma |
| `aliases` | `aliases` | nenhuma |
| `continente` | `categoria` | slug: `América` vira `america` |
| `dificuldade` | `nivel` | nenhuma (40 / 50 / 30) |
| `dicas` (exatamente 3 textos) | `pistas` | nenhuma, mesma ordem. Dica 1 grátis; dicas 2 e 3 pagas |
| `similares` (códigos ISO) | `alternativas` | slug de cada código: `BO` vira `bo`. Pool preferido dos distratores, não lista fechada (SPECS, seção 0) |
| `capital` | `extras.capital` | nenhuma. Em 5 países com capital disputada, traz a mais reconhecida |
| `coresDaBandeira` | `extras.coresDaBandeira` | nenhuma. Base da descrição neutra de acessibilidade |
| `dica` (opcional) | `extras.dica` | texto da ressalva da capital, ou `null`. Fora de `pistas` |
| `iso`, `continente` | `extras` | `{"iso": "BR", "categoria_original": "América", "capital": "Brasília", "coresDaBandeira": ["verde", "amarelo", "azul", "branco"], "dica": null}` |

Ressalvas: Bolívia (La Paz; Sucre é a constitucional), África do Sul (Pretória; Cidade do Cabo e Bloemfontein), Países Baixos (Amsterdã; sede do governo em Haia), Israel (Jerusalém; Tel Aviv sedia a maioria das embaixadas) e Costa do Marfim (Yamoussoukro; Abidjan é a maior cidade). A outra capital está em `extras.dica`.

### 2.2 `data/forca.json` → `build/forca.json` (650 palavras)

| Origem | Destino | Transformação |
|---|---|---|
| `palavra` | `nome` | nenhuma (acento preservado) |
| `normalizada` | `id` | slug: `FEIJOADA` vira `feijoada`. O original fica em `extras.normalizada`, que é a chave de comparação: A a Z, sem espaço. |
| (ausente) | `aliases` | `[]` |
| `categoria` | `categoria` | slug sem acento: `expressoes-gírias-regionais` vira `expressoes-girias-regionais` |
| `dificuldade` | `nivel` | nenhuma (195 / 295 / 160) |
| `dica` | `pistas` | `[dica]`, uma pista só |
| (ausente) | `alternativas` | `[]` |
| `normalizada`, `categoria` | `extras` | `{"normalizada": "FEIJOADA", "categoria_original": "comida"}` |

- **Ordem do arquivo:** `build/forca.json` sai ordenado por `id`. A palavra do dia é o item de índice `(k × 311) mod N` nessa ordem, com N = 650 e k = dias desde 2026-01-01 na data de Brasília (UTC−3). Trocar N ou a ordem muda a palavra de todos os dias: o banco fica congelado antes do lançamento.
- **Filtros:** `palavra` só A a Z depois de tirar acento; 4 a 12 letras; sem espaço, hífen ou símbolo.
- **Níveis:** por familiaridade, não por tamanho (`data/forca-regras.md`).

### 2.3 `data/filmes.json` → `build/filmes.json` (150 títulos)

| Origem | Destino | Transformação |
|---|---|---|
| `titulo` | `nome`; `id` = slug | nenhuma no nome |
| `aliases` | `aliases` | nenhuma |
| `genero` | `categoria` | slug: `Ficção Científica` vira `ficcao-cientifica` |
| `dificuldade` | `nivel` | nenhuma (60 / 65 / 25) |
| `emojis.nivel1`, `nivel2`, `nivel3` | `pistas[0]`, `pistas[1]`, `pistas[2]` | Ordem de revelação: linha 1 grátis; linhas 2 e 3 pagas. Faixas: linha 1 com 3 ou 4 emojis; linha 2, 4 ou 5; linha 3, 5 ou 6 |
| `alternativas` (títulos) | `alternativas` (slug de cada título) | Todo título precisa existir no banco; o conversor falha se não existir |
| `ano` | `extras.ano` | Base da pista "Década" |
| `dica` | `extras.dica` | Texto livre. Não entra em `pistas` (seção 6, item 1). |
| `genero` | `extras.categoria_original` | nenhuma |

### 2.4 `data/logos.json` → `build/logos.json` (100 marcas)

A origem é um objeto; a lista está em `marcas`. Esta tabela segue a versão 2 do dado (4 pistas, sem cor).

| Origem | Destino | Transformação |
|---|---|---|
| `nome` | `nome`; `id` = slug | nenhuma |
| `aliases` | `aliases` | nenhuma |
| `categoria` | `categoria` | já é slug |
| `dificuldade` | `nivel` | nenhuma (42 / 47 / 11) |
| `dicas` (exatamente 4 textos) | `pistas` | nenhuma, mesma ordem. Pista 1 (setor) grátis; pistas 2 a 4 pagas |
| (ausente) | `alternativas` | `[]`: o motor sorteia 3 marcas da mesma `categoria` |
| (ausente) | `extras` | `{"categoria_original": "tecnologia"}`. Cor e `simple_icons_slug` saíram na versão 2 (LOGOS.md, seção 1) |
| `fonte_dados` | `fonte` (envelope) | Para créditos |
| `versao`, `modo`, `gerado_em`, `total` | (não copiados) | O envelope do build tem o próprio cabeçalho |

---

## 3. Validação

`tools/roadmap_convert.py` faz tudo em uma passada. Se houver qualquer erro, imprime todos (até 60), sai com código 1 e não grava nada em `build/`.

**Erros (bloqueiam)**
- Arquivo ausente, JSON inválido, raiz de tipo errado.
- Campo obrigatório ausente ou de tipo errado. `dificuldade` fora de 1 a 3.
- Bandeiras: `capital` e `coresDaBandeira` obrigatórios; `dicas` com exatamente 3 textos; `dica`, se existir, não vazia; ao menos 4 países em cada nível (4 opções).
- `id`, `nome` ou alias repetido, ou colidindo entre itens (sem acento, sem caixa).
- Alternativa que não existe no jogo, repetida ou apontando para o próprio item.
- Spoiler: nome ou alias aparece numa pista (Filme: na `dica`; Bandeiras: nas pistas e em `extras.dica`). Compara palavra inteira.
- Forca: `normalizada` diferente de `palavra` sem acento em maiúsculas; caractere fora de A a Z (sem espaço ou hífen); 4 a 12 letras; dica com a palavra ou um trecho de 5 letras dela; menos de 5 categorias; categoria sem palavra de algum nível (1, 2 ou 3).
- Filme: `ano` fora de 1900 até o ano corrente; linha de emoji fora de 3-4 (linha 1), 4-5 (linha 2) ou 5-6 (linha 3).
- Logos: `dicas` com número de pistas diferente de 4; categoria com menos de 4 marcas (4 opções).

**Avisos (não bloqueiam, aparecem no resumo)**
- Forca: `mdc(311, N) != 1`, o que deixa o ciclo da palavra do dia menor que N.

**Não são checados pelo conversor** (exigem conferência humana, PLANO seção 10): precisão de nome, capital, continente, ano, cores, dicas e fatos das marcas; se a palavra da forca tem um único sentido; se as linhas de emoji são inequívocas.

---

## 4. Consumo no app (fora deste passo)

- `build/*.json` é a fonte de `iosApp/Resources/SubGames/`. A cópia é tarefa do dono A (PLANO seção 12). Este documento não toca em `iosApp/`.
- Mapa entre o `SubGameID` do PLANO (seção 3.2) e o arquivo:

| `SubGameID` | Arquivo | Bundle |
|---|---|---|
| `flags` | `bandeiras.json` | `Resources/SubGames/` |
| `hangman` | `forca.json` | `Resources/SubGames/` |
| `movies` | `filmes.json` | `Resources/SubGames/` |
| `logos` | `logos.json` | `Resources/SubGames/` |

- O motor comum decodifica só os 7 campos de cima. `extras` é decodificado por jogo.
- Rótulo de categoria na tela: `extras.categoria_original` (texto da origem) ou uma tabela no app, chaveada por `categoria`.

---

## 5. Como rodar

```
python3 -I docs/roadmap-2.2.0/tools/roadmap_convert.py
```

- Só biblioteca padrão. Não precisa de rede.
- Relê `data/` a cada execução. O resumo mostra `origem sha256`, então comparar duas execuções diz se a origem mudou.
- Também imprime a palavra do dia de hoje (Brasília), para conferência da fórmula.

---

## 6. Decisões de esquema em aberto

1. **Dica do filme.** A origem tem uma `dica` em texto por filme, que o SPECS não prevê. Hoje fica em `extras.dica`. Se virar pista, entra em `pistas` depois das três linhas de emoji.
2. **Capital das bandeiras. Resolvida.** Capital e cores estão em `extras` (`capital`, `coresDaBandeira`). Nas 5 capitais com ressalva, o campo traz a mais reconhecida e `extras.dica` cita a outra.
3. **Gênero e década do filme.** Não são gravados como pistas. Saem de `categoria` e `extras.ano` no momento da pista.
4. **Pistas geradas pelo motor.** A primeira letra (Bandeiras, Logos) é calculada pelo motor a partir de `nome`. `pistas` guarda só o texto curado.

---

## 7. Estado da última execução (2026-12-22, após a revisão)

| Jogo | Itens | Nível 1 / 2 / 3 | Meta citada nos docs |
|---|---|---|---|
| Bandeiras | 120 | 40 / 50 / 30 | 193 (PLANO) ou 195 (SPECS): aberta |
| Forca | 650 | 195 / 295 / 160 | banco fechado em 650 |
| Filme | 150 | 60 / 65 / 25 | 120 a 150 (PLANO): atendida |
| Logos | 100 | 42 / 47 / 11 | 100 (SPECS dizia cerca de 120; ajustado) |

Erros: nenhum. Avisos: nenhum. Palavra do dia em 22/12/2026: índice 555 (`tacada`).

Os números mudam quando os dados mudam. Rode o conversor para ver o estado atual.

---

## 8. Divergências entre SPECS, PLANO e dados

Registradas aqui e atualizadas após a revisão dos dados. Itens resolvidos seguem o SPECS.

| Tema | Antes (SPECS / PLANO / dados) | Situação |
|---|---|---|
| Bandeiras: pontuação | SPECS: 100 − 25×erros − 15 − 20 / PLANO: 100 − 20 por dica | Resolvida: SPECS, com dicas 2 e 3 a −15 e letra a −20 |
| Bandeiras: pistas | SPECS: continente e letra / PLANO: continente, letra e capital / dados: 3 dicas | Resolvida: 3 dicas (dica 1 grátis) e primeira letra |
| Bandeiras: opções | SPECS: 2 do mesmo continente + 1 de outro / PLANO: 3 da região ou do mundo | Resolvida: 4 opções, pela seção 0 do SPECS |
| Bandeiras: banco | SPECS: 195 / PLANO: 193 / dados: 120 | Aberta: 120 hoje (ROADMAP.md, riscos) |
| Forca: categorias | SPECS: 5 fixas / dados: 10 | Resolvida: 5 categorias distintas, sorteadas entre as 10 |
| Forca: pontuação | SPECS: 100 − 12×erros − 20 − 15 / PLANO: 100 − 10×erros | Resolvida: SPECS. Dica grátis após 3 erros (`forca-regras.md`) segue em aberto |
| Forca: tamanho | SPECS: 4 a 14 / PLANO: 4 a 12 / dados: 4 a 12 | Resolvida: 4 a 12 |
| Forca: níveis | SPECS: faixa de tamanho por rodada / dados: familiaridade | Resolvida: níveis 1, 1, 2, 2, 3 |
| Forca: palavra do dia | SPECS: SHA-256 / forca-regras: (k × 311) mod N | Resolvida: (k × 311) mod N, sem SHA-256 |
| Forca: palavras | SPECS: cerca de 300 / PLANO: 1.000 a 1.500 / dados: 650 | Resolvida: 650 |
| Filme: pistas | SPECS: 3 linhas + gênero e década / PLANO: 5 pistas escritas / dados: 3 linhas e 1 `dica` | Resolvida: 5 pistas no total (3 linhas, gênero e década) |
| Filme: emojis por linha | SPECS: 3, 5, 7 / dados: 3, 5, 6 | Resolvida: faixas 3-4, 4-5 e 5-6 (dados dentro) |
| Filme: linhas acumuladas | SPECS: "próxima linha" (ambíguo) | Aberta (AUDITORIA_FILMES.md, decisão 2) |
| Logos: pistas | SPECS: 3 / PLANO: 5 / dados: 4 | Resolvida: 4 |
| Logos: esquema | PLANO: `id`, `brand`, `sector`, `clues`, `image` / dados: esquema único | Resolvida: esquema único (seção 2.4) |
