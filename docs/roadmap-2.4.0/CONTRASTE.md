# Contraste no modo alto contraste (2.4.0)

Razões calculadas pela fórmula WCAG 2.x: luminância relativa L = 0,2126 R + 0,7152 G + 0,0722 B, com os canais linearizados (sRGB); razão = (L maior + 0,05) / (L menor + 0,05).

Limiares: texto normal AA 4,5:1 e AAA 7:1; componente de interface (borda necessária para identificar) 3:1 (1.4.11). Bordas decorativas não entram nessa regra e a tabela as marca.

## Fundos escuros

| Par (texto ou acento sobre fundo) | bgImmersive #0F0A1C | surfaceDark #1B1330 | surfaceSpy #24173F | Nível |
|---|---|---|---|---|
| textPrimaryDark #F7F5FF | 18,01 | 16,46 | 15,33 | AAA |
| textSecondaryDark #A59EC0 (normal) | 7,64 | 6,98 | 6,50 | AA; AAA só no bgImmersive |
| textSecondaryStrong #D9D4F0 (alto) | 13,54 | 12,37 | 11,52 | AAA |
| accentLime #C8F169 (normal) | 15,03 | 13,74 | 12,80 | AAA |
| accentLimeStrong #D4FF3D (alto) | 16,82 | 15,37 | 14,32 | AAA |
| accentCoral #FF6B6B (normal) | 7,00 | 6,40 | 5,96 | AA; AAA só no bgImmersive |
| accentCoralStrong #FF8674 (alto) | 8,25 | 7,54 | 7,02 | AAA em todos (7:1 mínimo) |

## Texto escuro sobre disco ou botão lime e coral

O texto de cor `textOnLime` (#141026) sobre o preenchimento:

| Preenchimento | Normal | Alto | Nível |
|---|---|---|---|
| lime | 14,35 (#C8F169) | 16,05 (#D4FF3D) | AAA nos dois |
| coral | 6,69 (#FF6B6B) | 7,88 (#FF8674) | normal AA; alto AAA |

## Bordas e componentes

| Elemento | Normal | Alto | Razão contra o fundo | Nível |
|---|---|---|---|---|
| Borda de cartão escuro | branco 8% | branco 40% | 1,19 a 1,25 normal; 3,72 a 3,79 alto | alto cumpre 3:1 (1.4.11) |
| Contorno do botão ghost | 40% do texto | 100% do texto | 3,60 normal; 16,46 alto (sobre surfaceDark) | normal cumpre 3:1; alto AAA |
| Chip (texto sobre fundo do chip) | 5,77 | 9,38 | texto 6,98 e 12,37 sobre surfaceDark | normal AA; alto AAA |
| Borda de cartão claro | preto 6% | preto 40% | 1,14 normal; 2,82 a 2,85 alto | abaixo de 3:1 (decorativa) |

A borda de cartão claro não chega a 3:1 mesmo em 40% de preto. Ela é decorativa, porque o cartão branco já se distingue pela sombra. Subir para 3:1 pediria preto a cerca de 55%, o que pesa demais no visual. Fica registrado como limitação.

## Decisão sobre o coral

O pedido era coral "mais saturado" com 7:1 nos fundos. A busca no espaço de cores mostrou que os dois pedidos não cabem juntos em todos os casos:

- O coral normal (#FF6B6B) tem croma 0,58, mas só 6,40:1 no surfaceDark.
- Entre os corais com 7:1 nos três fundos escuros, o de maior croma é #FF8674 (croma 0,55, matiz 8°). Ele ainda fica um pouco abaixo do normal.
- Por isso o alto contraste ganha luminância, não saturação. O coral alto é mais claro e tem margem de 7,02:1 no pior fundo.

O lime alto (#D4FF3D) é o que ganha saturação de verdade: croma 0,76, contra 0,53 do normal, e continua em 14,32:1 no pior fundo.

## Onde o modo alto contraste atua

Por `DS.Color` e pelo ambiente `\.dsHighContrast`:

- `dsCard(dark:padding:)`: borda.
- `DSMicroLabel` e `DSChip`: texto secundário e acento, via `DS.Color.emphasized`.
- `DSPrimaryButtonBody` e `DSGhostButtonBody`: preenchimento lime e contorno.
- `DSAccessibleMark`: disco lime ou coral.

As assinaturas públicas não mudaram. Quem chama um componente com cor explícita, como `DSChip(tint:)`, recebe a versão alta só quando a cor é um dos tokens.

Pendência de integração: a troca vale no app inteiro só com `.dsHighContrastRoot()` aplicado à raiz (`iosApp/Sources/App/QuemSouEuApp.swift`, `RootView()`). Sem isso, a troca aparece na pré-visualização de Ajustes e nas telas recriadas depois.

## Fora do escopo desta tabela

- Cores de superfície clara (`DesignSystem.Palette.lightInk`, `lightInkMuted`): já passam AA e não mudam com o modo.
- Textos com `DS.Color.textSecondaryDark` escritos direto nas telas (por exemplo, o resultado da Forca): usam a cor normal, sem o alto contraste.
- Dark mode do sistema: não alterado.

## Como verificar

Recalcular com a fórmula acima ou com qualquer calculadora WCAG. Conferir no simulador com Ajustes > Acessibilidade > Tela > Escurecer cores e com o interruptor "Alto contraste" em Ajustes > Leitura. Não houve execução no aparelho nesta rodada.
