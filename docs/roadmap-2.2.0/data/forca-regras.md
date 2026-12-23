# Forca: regras (2.2.0)

Dados: `forca.json`, 650 entradas com `palavra`, `normalizada`, `categoria`, `dificuldade` (1 a 3) e `dica`. São 10 categorias, com 65 entradas cada.

- **Normalizada:** `palavra` em maiúsculas, sem acento e sem cedilha (Ç vira C). Ex.: "pamonha" vira PAMONHA; "Ilhéus" vira ILHEUS. A `palavra` mantém acentos e a capitalização de nomes próprios.
- **Palavra:** de 4 a 12 letras, sem espaço nem hífen.
- **Dificuldade:** definida pela familiaridade da palavra, não só pelo tamanho. O tamanho limita o nível 1 e força o nível 3 a partir de 11 letras.
  - Nível 1: palavra comum, que qualquer brasileiro conhece, com até 8 letras. Ex.: cachorro, feijão, praia.
  - Nível 2: palavra conhecida, mas menos frequente. Também é nível 2 a palavra de 9 ou 10 letras que não for rara.
  - Nível 3: palavra rara, regional ou técnica. Também é nível 3 toda palavra de 11 ou 12 letras.
  - Palavra comum com 9 letras ou mais nunca é nível 1.
- **Distribuição do banco:** 195 de nível 1 (30,0%), 295 de nível 2 (45,4%) e 160 de nível 3 (24,6%). Alvo 30/45/25, com tolerância de 4 pontos por nível. Cada categoria tem pelo menos 15 de nível 1 (hoje de 16 a 23; profissões tem 21).
- **Distribuição por rodada (partida de 5 rodadas, solo):**
  - Rodadas 1 e 2: nível 1. Se a categoria não tiver nível 1, nível 2 (não ocorre hoje).
  - Rodadas 3 e 4: nível 2.
  - Rodada 5 (última): nível 3, sempre.
  - Os níveis não seguem mais a faixa de tamanho do SPECS (4 a 7, 6 a 10 e 8 a 14 letras). Há 38 de nível 1 com 8 letras, 33 de nível 2 com 4 a 5 letras e 81 de nível 3 com 4 a 7 letras. Se o SPECS exigir essas faixas, o sorteio deve filtrar também por tamanho.
- **Erros:** o jogador tem 6 erros. No 6º, a partida termina em derrota e a palavra é revelada.
- **Dica grátis:** liberada após 3 erros, sem custo. A dica nunca contém a palavra nem uma raiz dela: nenhuma sequência de 5 letras seguidas da palavra normalizada (para palavras de até 5 letras, a palavra inteira). Conflito: o SPECS (seção 4) cobra −20 pela dica escrita. Decisão em aberto (ROADMAP.md).
- **Palavra do dia:** uma palavra por dia, igual para todos, pela data no fuso de Brasília. Regra (decidida; a fórmula SHA-256 do SPECS foi removida):
  - N = número de entradas de `build/forca.json` (650), na ordem por `id`.
  - k = dias desde 2026-01-01 na data de Brasília (UTC−3).
  - i = (k × 311) módulo N. Como 311 é primo e não divide N (mdc(311, 650) = 1), i percorre todas as entradas antes de repetir, em ciclo de 650 dias.
  - Palavra do dia = entrada de índice i de `build/forca.json` (base 0). Em 22/12/2026, k = 355 e i = 555.
  - Não usa a regra de rodadas: vale qualquer nível.
  - Trocar N ou a ordem do arquivo muda a palavra de todos os dias. Congelar o arquivo antes do lançamento.
- **Comparação:** o jogador digita sem acento e cada letra é conferida contra `normalizada`. A `palavra`, com acentos, aparece ao final.
