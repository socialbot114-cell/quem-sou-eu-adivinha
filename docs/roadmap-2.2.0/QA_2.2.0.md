# QA manual 2.2.0 no iPhone

Escopo: Qual bandeira? (solo) e Forca Brasileira (solo e passa o celular), mais os cartões novos na Início.
Aparelho: um iPhone físico. Registrar modelo, versão do iOS, build e se a Apple Intelligence está ativa.
Regra: o simulador não mostra resposta errada. Conteúdo e pistas se conferem à mão (ver `ROADMAP.md`, seção 5).

## Acentos na Forca

- [ ] 1. Palavra do banco com Ç: tocar C revela o Ç, e a palavra mostra Ç, não C.
- [ ] 2. Palavra do banco com til: tocar A revela o Ã.
- [ ] 3. Palavra do banco com acento agudo: tocar E revela o É.
- [ ] 4. Palavra do banco com circunflexo: tocar E revela o Ê.
- [ ] 5. Letra já usada fica desabilitada e não gasta vida: tocar a mesma letra de novo não tira erro.
- [ ] 6. Passa o celular, escolha da palavra com acento (ex.: "maçã"): aceita a palavra, o campo fica oculto e "Mostrar palavra" informa o estado.

## Reduzir movimento

- [ ] 7. Com Reduzir Movimento ligado, Qual bandeira? troca de rodada só com fade, sem flip.
- [ ] 8. Forca com Reduzir Movimento: a letra não desce até o espaço, e o boneco aparece sem animação.
- [ ] 9. Forca perdida com Reduzir Movimento: as peças do boneco aparecem de uma vez, com a palavra junto.
- [ ] 10. Passa o celular na Forca com Reduzir Movimento: a cortina de 200 ms não aparece.

## VoiceOver

- [ ] 11. Forca: a palavra é lida como "Palavra: C, A, V, A, L, O. Seis letras. Categoria: bichos." (exemplo da palavra CAVALO).
- [ ] 12. Teclado: "Letra A, ainda não usada"; letra usada é lida como "usada, existe" ou "usada, não existe".
- [ ] 13. O desenho da forca fica oculto do VoiceOver, que lê "N erros de 6".
- [ ] 14. Qual bandeira?: as opções são botões "Opção: <país>"; a opção eliminada é lida como "Opção eliminada".
- [ ] 15. Erro em Qual bandeira? é anunciado: "Errado. Restam 3 opções. −25 pontos.".
- [ ] 16. Os cartões "Qual bandeira?" e "Forca Brasileira" na Início são lidos como botões com o nome do jogo.

## Dynamic Type

- [ ] 17. Tamanho de acessibilidade máximo na Início: os cartões novos não cortam texto e a rolagem alcança tudo.
- [ ] 18. Forca com Dynamic Type grande: micro-label e pistas quebram linha sem sobrepor; o teclado segue usável.
- [ ] 19. Teclado da Forca: teclas de 44 pt em 7 colunas, que cabem em 360 pt de largura (simulador ou janela redimensionada).
- [ ] 20. Qual bandeira? com Dynamic Type de acessibilidade: as opções empilham e "Não sei" continua visível.

## App em segundo plano

- [ ] 21. Forca solo: ir para segundo plano no meio da palavra; ao voltar, "Continuar partida" retoma com as mesmas letras e erros.
- [ ] 22. Qual bandeira?: ir para segundo plano numa rodada; ao voltar, a mesma pergunta e a mesma pontuação.
- [ ] 23. Passa o celular na Forca, durante a escolha da palavra: sair do app apaga a palavra e volta ao handoff "Quem escolhe".
- [ ] 24. Alternador de apps (app switcher) mostra a tela de privacidade durante uma partida.

## Sem rede

- [ ] 25. Modo avião: abrir o app e jogar Qual bandeira? e Forca solo, sem erro nem alerta de rede.
- [ ] 26. Modo avião: "Palavra do dia" abre, e a palavra é a mesma que aparece com rede no mesmo dia (data de Brasília).
- [ ] 27. Modo avião: Impostor e Onde Estou? funcionam sem IA, e o jogo não mostra aviso de IA indisponível.
- [ ] 28. Modo avião: o recorde de Qual bandeira? e da Forca sobrevive a fechar e abrir o app.

## Conteúdo e dados

- [ ] 29. Palavra do dia confere com a fórmula (k × 311) mod 650 sobre `build/forca.json`, ordenado por `id`, em três dias diferentes.
- [ ] 30. Qual bandeira?: as pistas (dica 2, dica 3 e primeira letra) não citam o nome do país; a frase do narrador com a capital aparece só depois da resposta.
