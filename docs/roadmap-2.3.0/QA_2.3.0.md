# QA 2.3.0: testes manuais no iPhone

Status: rascunho. Preencha cada item com OK, FALHA ou N/A e uma linha de observação. Os itens 15 e 17 e os 8 a 12 ligam as notas de loja (`store-kit/RELEASE_2.3.0.md`, seção (b)) ao que o app faz de fato.

Antes de começar: aparelho com iOS 26 ou mais novo (para testar a IA); build de TestFlight do commit da 2.3.0; app desinstalado para o item 1; uma partida de cada modo já feita para os itens de Progresso.

## Onboarding

1. [ ] Primeira abertura (app recém-instalado) mostra o onboarding, com o botão "Pular".
2. [ ] Tocar "Pular" leva à Início sem passar pelas telas do onboarding.
3. [ ] "Conhecer a missão" abre a segunda tela; "Escolher categoria" abre as categorias.
4. [ ] Depois de fechar e abrir o app, o onboarding não reaparece.

## Navegação

5. [ ] Engrenagem da Início (Ajustes) abre a tela "Ajustes"; voltar retorna à Início.
6. [ ] Botão de Progresso abre a tela com cinco abas com estes nomes: Estatísticas, Conquistas, Mapa, Missões, Revisão.
7. [ ] Abas da barra inferior (Início, Jogar, Coleção, Perfil) respondem ao toque sem cobrir o conteúdo.

## Ajustes

8. [ ] "Usar IA no aparelho" liga e desliga, e o estado continua depois de fechar e abrir o app.
9. [ ] Em aparelho sem Apple Intelligence, com a IA ligada, o jogo usa frases prontas e não trava nem atrasa a rodada.
10. [ ] Trocar o tom entre Calmo, Zoeiro e Sério muda as falas do narrador em uma rodada de Qual bandeira?.
11. [ ] Com "Vibração" ligada, o aparelho vibra em acerto e erro; desligada, não vibra.
12. [ ] "Lembrete diário": ativar pede permissão de notificação; o horário escolhido dispara o aviso.

## Progresso

13. [ ] Estatísticas mostra números que batem com as partidas jogadas (conte uma partida de cada modo).
14. [ ] Conquistas mostra cartões bloqueados e desbloqueados; uma conquista muda de estado ao cumprir o critério.
15. [ ] Mapa mostra o que a nota de loja descreve. Se não mostrar, registre e tire a frase da loja.
16. [ ] Missões lista as missões da semana com o progresso de cada uma.
17. [ ] Revisão mostra erros recentes e a partir deles dá para voltar ao jogo.
18. [ ] Trocar de aba no controle segmentado não perde o conteúdo nem a posição da rolagem.

## Jogos

19. [ ] Qual bandeira?: a rodada completa; a opção errada fica desabilitada e a rodada termina.
20. [ ] "Sair" durante a partida volta à Início sem travar.
21. [ ] Partida completa (10 rodadas) aparece em Estatísticas.
22. [ ] Uma rodada e "Sair": registre se a partida aparece no Progresso. Hoje ela só é gravada ao fim das 10 rodadas; anote o comportamento para decidir antes da loja.
23. [ ] Forca Brasileira: tocar C revela Ç (acento conta como a letra base).
24. [ ] Botão de relatar resposta grava o relato, e o relatório sai pelo botão de exportar em Ajustes.

## Acessibilidade

25. [ ] VoiceOver na Início lê os cartões na ordem visual, de cima para baixo.
26. [ ] VoiceOver em Qual bandeira?: as opções são lidas com o nome do país, e "Sair" é anunciado.
27. [ ] Dynamic Type no maior tamanho: Ajustes e Progresso não cortam texto.
28. [ ] Com "Reduzir Movimento" ligado, as transições ficam curtas e sem efeitos de movimento.

## Dados e aparência

29. [ ] Modo avião: Forca Brasileira e Qual bandeira? terminam uma partida inteira sem erro na tela.
30. [ ] Modo claro e modo escuro: Ajustes e Progresso têm contraste legível.
