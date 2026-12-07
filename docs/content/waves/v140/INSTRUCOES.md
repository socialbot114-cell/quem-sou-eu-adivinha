# Lote 1.4.0: instruções para cada agente

O jogo "Quem Sou Eu?" faz perguntas de sim ou não até adivinhar em quem o jogador pensou. O público é brasileiro, de crianças a adultos. Você escreve **um lote** de personagens. Trabalhe só com o seu conhecimento: **sem internet**.

## Quem entra

- Pessoas que um brasileiro comum conhece. Fama no Brasil vale mais do que fama mundial.
- Só quem tem artigo na **Wikipédia em português**. Se tiver dúvida de que existe, escolha outra pessoa.
- Nada de criminosos, nem de pessoas conhecidas só por crime, tragédia ou escândalo. Nada de menores sem carreira pública.
- Animais: espécies que um brasileiro reconheceria.

## Formato: uma linha JSON por personagem

Arquivo: `docs/content/waves/v140/<slug>.jsonl`

Pessoa:
{"name":"Will Smith","title":"Will Smith","category":"Cinema e TV","gender":"M","birth":1968,"alive":1,"country":"Estados Unidos","profession":"Ator e rapper","yes":["actor","singer","comedian","oscar_winner","superhero_film"]}

Animal:
{"name":"Capivara","title":"Capivara","category":"Animais","profession":"Mamífero","emoji":"🦫","yes":["animal_mamifero","animal_pelos","animal_roedor","animal_folhas","animal_menos_100kg","animal_menos_30kg","animal_menos_3kg"]}

- `name`: o nome que o brasileiro usa (apelido ou nome artístico, não o nome civil completo).
- `title`: título exato do artigo na Wikipédia em português (com desambiguação, se houver).
- `category`: exatamente a categoria do seu lote.
- `gender`: "M" ou "F". `birth`: ano em número inteiro (negativo se for antes de Cristo). `alive`: 1 ou 0 (hoje é dezembro de 2026).
- `country`: em português ("Estados Unidos", "Reino Unido", "Coreia do Sul"). `profession`: curta, no gênero certo ("Atriz e apresentadora").
- `yes`: **somente** as etiquetas VERDADEIRAS da lista da categoria. Tudo que não estiver na lista vira NÃO. Confira a lista inteira de cada pessoa.
- `unsure` (opcional): etiquetas em que você não tem certeza. Use pouco.

## Etiquetas

Liste as etiquetas com `python3 scripts/wave140.py vocab "<Categoria>"`. Use **só** nomes dessa lista.

Não precisa marcar: gênero, ano de nascimento, "é brasileiro", "está vivo", nem "é do futebol". O sistema calcula isso.

Animais: as 17 primeiras etiquetas (alimentação, peso, noturno, ameaça) você responde de memória. Depois o sistema troca por dados científicos quando encontra a espécie. O peso é cumulativo: se a espécie pesa menos de 30 g, marque também "menos de 300 g", "3 kg", "30 kg" e "100 kg". Use "animal_classe_*" para a classe: é a etiqueta mais importante do animal.

## Como trabalhar

1. Rode `python3 scripts/wave140.py vocab "<Categoria>"` para cada categoria do seu lote.
2. Escreva em blocos de até 60 linhas. O primeiro bloco com `cat > arquivo <<'EOF'`; os seguintes com `cat >> arquivo <<'EOF'`. Assim, o que já está escrito fica salvo se você for interrompido.
3. Depois de cada bloco, rode `python3 scripts/wave140.py check <slug>` e corrija erros, repetidos e gêmeos.
4. Pare quando chegar à meta ou ao fim das sugestões. Menos linhas com precisão vale mais do que muitas com erro.

Precisão importa mais que volume. Uma etiqueta errada faz o jogo errar a pessoa. Não chute prêmios, clubes, partidas ou emissoras.

## Limites

Escreva **somente** no seu arquivo. Não altere outros arquivos, não use git, não crie scripts. Resposta final: no máximo 5 linhas (quantas linhas você escreveu, o que deixou de fora, dúvidas).
