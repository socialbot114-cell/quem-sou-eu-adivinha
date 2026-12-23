# Auditoria da Forca (2.2.0)

Arquivo revisado: `forca.json`. Regras atualizadas: `forca-regras.md`.

## Contagens: antes e depois

| | Antes (regra por tamanho) | Depois (regra por familiaridade) |
|---|---|---|
| Entradas | 650 | 650 |
| Nível 1 | 88 (13,5%) | 195 (30,0%) |
| Nível 2 | 341 (52,5%) | 295 (45,4%) |
| Nível 3 | 221 (34,0%) | 160 (24,6%) |
| Alvo 30 / 45 / 25 (±4) | não atingido | atingido |

Por categoria (nível 1 / 2 / 3; 65 entradas cada):

| Categoria | Antes | Depois |
|---|---|---|
| comida | 6 / 39 / 20 | 22 / 22 / 21 |
| bichos | 13 / 35 / 17 | 21 / 29 / 15 |
| cidades-brasil | 2 / 42 / 21 | 17 / 31 / 17 |
| esportes | 12 / 31 / 22 | 21 / 28 / 16 |
| profissoes | 0 / 30 / 35 | 21 / 29 / 15 |
| casa | 10 / 42 / 13 | 23 / 29 / 13 |
| natureza | 11 / 39 / 15 | 17 / 35 / 13 |
| expressoes-gírias-regionais | 11 / 29 / 25 | 17 / 30 / 18 |
| musica-folclore | 12 / 20 / 33 | 16 / 33 / 16 |
| corpo | 11 / 34 / 20 | 20 / 29 / 16 |

## Critério aplicado

- Nível 1: palavra comum que qualquer brasileiro conhece, com até 8 letras.
- Nível 2: conhecida, mas menos frequente; ou 9 a 10 letras que não sejam raras.
- Nível 3: rara, regional ou técnica; ou 11 a 12 letras.
- A classificação foi feita palavra a palavra, por julgamento. Não há medida de frequência de corpus no projeto. Cidades entram como nível 1 quando qualquer brasileiro as conhece (ex.: Recife, Gramado).

## Alterações

- **Tamanho:** removidas as palavras de 3 letras (axé) e de 13 e 14 letras (Florianópolis, bibliotecário, liquidificador, halterofilismo). Agora o arquivo vai de 4 a 12 letras, sem nenhuma de 3, 13 ou 14.
- **Substituições (20, mantendo 65 por categoria):**

| Categoria | Saiu | Entrou | Motivo |
|---|---|---|---|
| cidades-brasil | Florianópolis (13) | Ilhabela | tamanho |
| profissoes | bibliotecário (13) | juiz | tamanho; profissão comum |
| casa | liquidificador (14) | parede | tamanho |
| esportes | halterofilismo (14) | treino | tamanho |
| musica-folclore | axé (3) | violão | tamanho |
| musica-folclore | pífano, toada, afoxé, cateretê, requebrado | tambor, flauta, guitarra, canção, dança | palavras raras trocadas por comuns, para ter nível 1 suficiente |
| casa | cômoda, poltrona, frigideira, chaleira, aquecedor, batedeira, lustre, carpete | beiral, marquise, batente, caixilho, peitoril, soleira, alpendre, platibanda | casa tinha poucas palavras de nível 3 |
| natureza | pântano, orvalho | praia, nuvem | mais palavras comuns de nível 1 |

- **Níveis reclassificados:** das 630 palavras mantidas, 1→1: 54; 1→2: 31; 1→3: 2; 2→1: 129; 2→2: 163; 2→3: 42; 3→2: 101; 3→3: 108.
- **Profissões:** antes sem nenhuma palavra de nível 1 (todas com 6 letras ou mais). Agora 21, todas com até 8 letras.
- **Dicas novas:** 20, das palavras substituídas.
- **Dicas reescritas: 12.** Continham uma sequência de 5 letras da própria palavra (raiz): quentão, caranguejo, patinação, futevôlei, feirante, contador, cabeleireiro, pizzaiolo, terremoto, antebraço, queijadinha, vaquejada.

## Verificação

- JSON válido, com o mesmo esquema (`palavra`, `normalizada`, `categoria`, `dificuldade`, `dica`). 650 entradas; 10 categorias com 65 cada.
- Conversor do projeto (`tools/roadmap_convert.py`, função `converter_forca`): 650 saídas, 0 erros, 0 avisos.
- Tamanho: de 4 a 12 letras (4: 49; 5: 62; 6: 133; 7: 138; 8: 130; 9: 76; 10: 39; 11: 15; 12: 8). Nenhuma de 3, 13 ou 14 letras.
- `normalizada`: 650 de 650 corretas (maiúscula, sem acento, Ç vira C).
- Duplicatas por `normalizada`: nenhuma.
- Dica contendo a palavra: nenhuma. Dica contendo sequência de 5 letras da palavra (ou a palavra inteira, se tiver até 5 letras): nenhuma.
- Nível 1: todas com até 8 letras.
- Palavras com espaço ou hífen: nenhuma.

## Pendências (decisão sua)

1. **Palavra do dia com fórmula divergente.** `forca-regras.md` usa (k × 311) módulo N. `SPECS.md`, seção 4, usa SHA-256 de "AAAA-MM-DD" módulo o tamanho do banco. Escolher uma antes do lançamento. Não alterei o SPECS.
2. **Faixas de tamanho do SPECS não cumpridas.** Há 38 de nível 1 com 8 letras (SPECS: rodadas 1 e 2 de 4 a 7), 33 de nível 2 com 4 a 5 letras (SPECS: rodadas 3 e 4 de 6 a 10) e 81 de nível 3 com 4 a 7 letras (SPECS: rodada 5 de 8 a 14). Se o SPECS exigir essas faixas, o sorteio filtra por tamanho.
3. **Tamanho máximo divergente no SPECS.** `SPECS.md` pede de 4 a 14 letras; `PLANO_TECNICO.md` pede de 4 a 12. O arquivo segue 4 a 12. O SPECS não foi alterado.
4. **Categorias do SPECS (modo Solo):** Animais, Comida, Lugares, Cultura brasileira e Objetos. O arquivo tem 10 categorias diferentes. Não alterado.
5. **Identificador com acento:** `expressoes-gírias-regionais`. Não alterado, para não quebrar referências. Sugestão: `expressoes-girias-regionais`.
6. **Classificação por julgamento.** Vale revisar, principalmente, cidades como nível 1 e os termos de música-folclore de nível 3.

Pendências da versão anterior resolvidas nesta revisão: alvo 35/40/25 não atingido; profissões sem nível 1; música-folclore com 33 de nível 3; axé com 3 letras; 13 e 14 letras.
