# Auditoria de `logos.json` (Qual a logo?, modo só texto)

Data: 2026-12-22. Arquivo revisado: `docs/roadmap-2.2.0/data/logos.json`, versão 2, 100 marcas.

## 1. Resultado

- 100 marcas, 4 pistas cada, na ordem setor → origem → curiosidade → quase óbvia.
- Categorias iguais às da versão 1: tecnologia 13, comida 13, esporte 12, moda 13, carros 13, varejo 13, bancos 13, mídia 10.
- Dificuldade: 1 = 42, 2 = 47, 3 = 11.
- Cor removida de todas as marcas (`cor_hex`, `cor_fonte`, `simple_icons_slug`). Sem imagem não há uso para cor, e os 49 slugs do Simple Icons não resolvem a questão de marca (ver `LOGOS.md`, seção 1).
- Checagem automática: nenhuma pista contém nome nem alias de sua própria marca (comparação sem acento, minúsculas e com limite de palavra). Nenhum token distintivo do nome aparece nas pistas.
- JSON válido, lido de volta com `json.load`.

## 2. Correções de fatos e de redação

Correções de fato e de precisão:

| Marca | Antes | Depois | Motivo |
|---|---|---|---|
| Reebok | "faz parte de um grupo alemão" | pertence desde 2022 ao grupo americano Authentic Brands Group | A Adidas vendeu a Reebok em 2021/2022. Erro grave. |
| Mercado Livre | "com sede na Argentina" | origem argentina, sede no Uruguai | Wikipédia: empresa de origem argentina, com sede no Uruguai. |
| Motorola | "foi comprada pela Lenovo" | a divisão de celulares pertence hoje à Lenovo | A Motorola Solutions segue americana. Precisão. |
| C6 Bank | "controladores" incluem grupo americano | um dos principais acionistas é grupo americano | Segundo a própria C6, o JPMorgan tem cerca de 46%. |
| Umbro | "fundada em Manchester" | fundada em 1924, na Inglaterra | Wikipédia (en): fundada em 1924 em Cheshire; sede em Manchester. |
| Asics | "criada por um treinador" | sigla de frase latina; sede em Kobe | Fundador não confirmado. Removido. |
| Havaianas | "lançada nos anos 1960" | marca da Alpargatas, brasileira | Década não confirmada em fonte. Removido. |
| Ponto Frio | "começou vendendo geladeiras" | fundada em 1946 no Rio por imigrante romeno | Fato de produto não confirmado. Removido. |
| BTG Pactual | "sede no centro financeiro de São Paulo" | sede em São Paulo | Frase imprecisa. |
| Pepsi | "numa farmácia do sul dos EUA" | numa farmácia de New Bern, Carolina do Norte | Local preciso (Wikipédia). |
| Banco Inter | "nos anos 1990" | começou em 1994 em Belo Horizonte | Ano exato (Wikipédia). |
| Santander | "origem espanhola" | origem na Cantábria | Região exata (Wikipédia). |
| Casas Bahia | "começou vendendo a prazo para famílias de baixa renda" | fundada em 1952 em São Caetano do Sul | Fato confirmado (Wikipédia). A frase anterior não era verificável. |
| iFood | "concorrente de apps de entrega" (vago) | controlado pela holandesa Prosus desde 2022 | Fato verificado (busca web). |
| Samsung | "logotipo é um nome escrito em letras azuis" | maior chaebol da Coreia do Sul | A pista quase revelava o nome. Trocada por fato. |

Nome e alias: a versão 1 já passava na checagem de que nenhum nome ou alias aparece nas pistas. A versão 2 mantém a regra e acrescenta checagem de tokens distintivos do nome (ex.: "Ford", "Renner", "Coca", "guaraná"), que também não aparecem nas pistas. Nas pistas novas, evitei palavras de fundadores que coincidem com a marca.

Versão 1 tinha 3 pistas por marca. Agora são 4, como pedido. Algumas pistas descrevem o logotipo (ex.: "o emblema é um losango", "hexágono vermelho"). Não são fatos, então vale decidir se saem (ver seção 4).

## 3. Marcas removidas e substituições

Substituições para manter 100. Critério: risco (nome comum, fato sensível ou origem disputada) ou dificuldade (pouco reconhecimento para público geral).

| Removida | Categoria | Motivo | Substituta |
|---|---|---|---|
| Farm | moda | Nome é palavra comum ("farm"), difícil de descrever sem citar. Fatos de fundação não confirmados. | Louis Vuitton |
| Osklen | moda | Dificuldade 3 com pouco reconhecimento fora do Rio. Fato sobre o fundador não confirmado. | Chanel |
| Extra | varejo | Nome é palavra comum ("extra"). Dica se repetiria com Pão de Açúcar (mesmo grupo). | IKEA |
| Americanas | varejo | Risco reputacional: fraude contábil e recuperação judicial desde 2023 (conhecimento geral, não buscado). Pistas sobre a empresa seriam sensíveis. | Walmart |
| Topper | esporte | Origem disputada: lançada na Argentina em 1975 pela Alpargatas, mas tratada como brasileira. Fontes conflitantes sobre seleção e donos. | New Balance |
| Sicredi | bancos | Dificuldade 3 e reconhecimento regional. Fatos conferidos e corretos, mas a marca é pouco conhecida no país todo. | HSBC |

Substitutas, com fatos verificados:
- New Balance: fundada em 1906 nos arredores de Boston, começou com suportes para o arco do pé (busca web).
- Chanel: fundada em 1910 em Paris (Wikipédia, en).
- Louis Vuitton: fundada em 1854 em Paris (Wikipédia, en).
- IKEA: fundada em 1943 em Älmhult, Suécia (busca web).
- Walmart: fundada em 1962 no Arkansas (Wikipédia, en).
- HSBC: fundado em 1865 em Hong Kong, sede em Londres (busca web).

Alias alterados:
- HBO Max: alias `Max` removido. É palavra genérica e a marca já teve o nome "Max" (conhecimento geral).
- Walmart: alias `Wal-Mart` acrescentado. Louis Vuitton: alias `LV` acrescentado.

## 4. Decisões pendentes

1. Pistas de logotipo. "Seu emblema é...", "logotipo é..." e "ícone..." são texto, mas descrevem imagem. Se o critério for só setor, origem e fatos, esses trechos saem e a quarta pista fica só com fatos ou dicas de produto. Por checagem de palavras-chave (logotipo, emblema, símbolo, ícone, cor, letra), cerca de 60 marcas têm pelo menos uma pista desse tipo.
2. Número de pistas nos testes. `PLANO_TECNICO.md` (testes `LogosCatalogTests`) fala em 5 pistas. A entrega agora é 4, como pedido. O teste precisa ser ajustado.
3. Esquema. O `PLANO_TECNICO.md` define `id`, `brand`, `sector`, `clues`, `image`. Este arquivo usa `nome`, `categoria`, `dicas`, `aliases`, `dificuldade`. Alinhar antes de ligar ao app (ver `LOGOS.md`, seção 4).
4. Dificuldade. 11 marcas estão em nível 3. Se o público de teste não reconhece várias delas, troque por marcas de nível 1 ou 2.

## 5. Fontes e pendências de fato

Conferido em fonte nesta revisão:
- Wikipédia (pt e en), resumos REST, em 2026-12-22: fundação, sede e origem de Google, Xiaomi, LG, Intel, Facebook, McDonald's, Burger King, Subway, Bob's, Habib's, KFC, Pizza Hut, Domino's, Starbucks, Coca-Cola, Pepsi, Guaraná Antarctica, Umbro, Under Armour, Speedo, Mizuno, Olympikus, Penalty, Lojas Renner, C&A, Hering, Colcci, Forever 21, Zara, Levi's, Vans, Lacoste, Fiat, Volkswagen, Chevrolet, Ford, Toyota, Renault, Nissan, Citroën, BMW, Magazine Luiza, Casas Bahia, Pão de Açúcar, Carrefour, Shopee, Amazon, Ponto Frio, Leroy Merlin, Bradesco, Banco do Brasil, Banco Inter, PagBank, PicPay, Netflix, Spotify, YouTube, Deezer, Twitch, SBT, Globoplay, HBO Max, Prime Video, Santander, Mercado Pago, BTG, Samsung, Motorola (1928), Peugeot (1810).
- Busca web: iFood (Prosus, 2022), Hering (1880, Blumenau), Pão de Açúcar (1948, doceria), New Balance (1906), Reebok (Authentic Brands Group, 2022), PagBank (2006, UOL), C6 Bank (JPMorgan, cerca de 46%), Olympikus (Vulcabras), Topper (origem disputada), Sicredi (1902, Nova Petrópolis), Microsoft (1975), Instagram (2010; compra de 2012 anunciada em US$ 1 bi), Dell (1984), Coca-Cola (1886), Nike (1964), BMW (1916, data oficial), Honda (1948), Vans (1966), Caixa (1861), HSBC (1865), IKEA (1943), Nubank (2013).

Conhecimento geral, sem fonte nesta rodada. Conferir antes de publicar:
- YouTube: comprado pelo Google em 2006.
- Itaú: fusão de Itaú e Unibanco em 2008.
- WhatsApp: criado por ex-funcionários do Yahoo.
- TikTok: pertence à ByteDance, de Pequim.
- Motorola: divisão de celulares vendida à Lenovo (2014).
- Under Armour: fundador foi jogador de futebol americano da Universidade de Maryland.
- Facebook: pertence à Meta.
- Drogasil: fusão com a Droga Raia em 2011.
- Havan: réplica da Estátua da Liberdade na fachada de algumas lojas.
- Riachuelo: sede em Natal, Rio Grande do Norte.
- Domino's: primeira pizzaria em Michigan (o ano 1960 está confirmado).
- Peugeot: começou com moedores de café, serras e ferramentas.
- HP: "criada por dois engenheiros, na Califórnia" (sem ano, garagem removida).
- Renault: sede na região de Paris (1899 confirmado).
- Jeep: origem como veículo militar americano na Segunda Guerra.
- HBO Max: nome anterior "Max" (alias removido).
- Detalhes de logotipo e produto (Lacoste, Chanel, Subway, Nike, Walmart, Burger King) são conhecidos, mas não foram buscados.

Auditoria humana ainda pendente, como registra a memória do projeto: as pistas de fato e as descrições de logotipo precisam de uma leitura final antes de publicar.
