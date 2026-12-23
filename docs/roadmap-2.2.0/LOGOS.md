# Qual é a marca? (2.3.0, texto) e Qual a logo? (2.4.0, imagem): riscos de marca, recomendação e dados

Data: 2026-12-22. Complementa `SPECS.md` e `PLANO_TECNICO.md` desta pasta. Esses dois documentos já definem "Logos" como texto na 2.3.0 e imagem só na 2.4.0, com licença. Este arquivo justifica essa decisão e entrega o banco de dados.

## 1. Riscos

**Marca registrada.** Logo é marca registrada (no Brasil, Lei 9.279/1996, com registro no INPI). Usar a imagem como pista num app com compra in-app é uso da marca, não menção nominativa. Escrever o nome da marca só na revelação do resultado é uso nominativo, bem mais defensável.

**Diretrizes da App Store** (texto lido em developer.apple.com, 2026-12-22):
- 5.2.1: "Don't use protected third-party material such as trademarks, copyrighted works, or patented ideas in your app without permission". É o motivo mais direto de rejeição para logos sem permissão.
- 4.1(c): não usar ícone, marca ou nome de outro desenvolvedor no ícone ou nome do app sem aprovação.
- 5.2.5 e 5.2.4: não parecer produto Apple e não sugerir endosso. Por isso Apple fica fora da lista.
- 5.2 (texto introdutório): titulares podem registrar reclamação pelo formulário da Apple, e o app pode ser removido.

**Simple Icons (CC0) não resolve a marca.** Lido no repositório `simple-icons/simple-icons`, branch develop:
- `LICENSE.md` é CC0 1.0. A CC0 renuncia ao direito autoral sobre o arquivo SVG, não à marca.
- `DISCLAIMER.md` diz: "Simple Icons is released under CC0 - though that doesn't mean to imply that all icons within the project are also CC0. Please see individual licenses where available." Também diz: "absence of license data for a particular icon does not imply that the icon is not released under a license" e "Simple Icons cannot be held responsible for any legal activity raised by a brand, or users of the package. We ask that our users seek the correct permissions".
- No dataset, 226 de 3.479 entradas têm campo `license` (Apache-2.0, MIT, CC-BY-SA-4.0, CC-BY-4.0, CC0-1.0 etc.). As 49 marcas da lista que existem no dataset não têm esse campo. A licença de cada ícone é desconhecida.

**Conclusão de risco.** Logo real via Simple Icons tem risco alto na App Store (5.2.1) e risco de remoção por pedido do titular. A licença CC0 não cobre isso.

## 2. Abordagens

| Abordagem | Risco | Custo | Serve ao jogo |
|---|---|---|---|
| Logo real via Simple Icons | Alto: marca e licença por ícone | Baixo | Sim |
| Logo real com permissão escrita de cada marca | Baixo | Alto: 100 contatos | Sim |
| Só texto: setor, origem e fatos; nome só na revelação | Baixo (nominativo) | Baixo | Sim, sem imagem. É o plano de 2.3.0 |
| Arte própria "estilo logo" | Médio: pode parecer cópia | Médio a alto | Só parcial, sem reconhecimento visual real |
| Ícone genérico de categoria mais cor | Baixo | Baixo | Fraco: categoria e cor entregam a resposta |

## 3. Recomendação

1. **Não usar logos reais nem arquivos do Simple Icons no build da App Store.** Vale para a 2.2.0 e a 2.3.0.
2. **Lançar "Qual é a marca?" como texto na 2.3.0**, conforme o plano: quatro pistas de setor, origem, fatos e curiosidade, e o nome só na revelação. Os dados já estão prontos para isso: as quatro pistas de cada marca são o texto do jogo.
3. **O mecanismo "borrado que fica nítido" só entra na 2.4.0**, e só com permissão escrita de cada titular, ou com arte própria vetorial que não copie o logo. Sem uma dessas, o recurso visual não tem como existir.
4. **Antes de qualquer logo real:** busca de marca no INPI e consulta a advogado de propriedade intelectual. Esta recomendação é técnica, não jurídica.

## 4. Dados: `data/logos.json` (versão 2)

- 100 marcas. Categorias: tecnologia 13, comida 13, esporte 12, moda 13, carros 13, varejo 13, bancos 13, mídia 10.
- Dificuldade: 1 = 42, 2 = 47, 3 = 11.
- Quatro pistas em PT-BR por marca, na ordem setor, origem, fatos e curiosidade. Checagem automática: nenhum nome ou alias aparece nas pistas.
- Sem `cor_hex` e sem `simple_icons_slug` (removidos na versão 2; ver seção 1).
- Schema: o do `ESQUEMA_UNICO.md` (seção 2.4). O esquema antigo do `PLANO_TECNICO.md` (`id`, `brand`, `sector`, `clues`, `image`) saiu.
- Fora da lista de propósito: Apple (5.2.4 e 5.2.5) e escudos de clubes de futebol, que são marcas muito protegidas.
- Fatos: parte conferida em fonte (AUDITORIA_LOGOS.md, seção 5). O restante é de memória e exige auditoria humana, como registra a memória do projeto.

## 5. Pendências

- Auditoria humana de 100% das pistas de fato e das descrições de logotipo.
- Decidir se as pistas que descrevem o logotipo ("o emblema é...") saem (AUDITORIA_LOGOS.md, seção 4, item 1).
- Schema: decidido (esquema único).

## Fontes

- Simple Icons, licença: https://github.com/simple-icons/simple-icons/blob/develop/LICENSE.md
- Simple Icons, aviso legal: https://github.com/simple-icons/simple-icons/blob/develop/DISCLAIMER.md
- Simple Icons, dataset: https://github.com/simple-icons/simple-icons/blob/develop/data/simple-icons.json
- Apple, App Store Review Guidelines: https://developer.apple.com/app-store/review/guidelines/
