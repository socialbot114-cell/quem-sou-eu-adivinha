# Design 2.0.0 — especificação (do usuário)

## Tokens (implementados em iosApp/Sources/DesignSystem/DSTokens.swift, enum `DS`)
| Token | Valor | Uso |
|---|---|---|
| DS.Color.bgImmersive | #0F0A1C | fundo dark de telas de segredo/resultado |
| DS.Color.surfaceDark | #1B1330 | cards sobre fundo escuro |
| DS.Color.surfaceSpy | #24173F | card revelado do impostor |
| DS.Color.surfaceLight | #FFFFFF | card claro |
| DS.Color.canvasLight | #F6F4FB | fundo claro lilás |
| DS.Color.brandPurple | #6C3BF4 | ação secundária / identidade |
| DS.Color.brandPurpleDeep | #2A1566 | glow e gradientes, verso da carta |
| DS.Color.accentLime | #C8F169 | CTA principal / sucesso / agente |
| DS.Color.accentCoral | #FF6B6B | impostor / alerta / erro |
| DS.Color.textOnLime | #141026 | texto sobre lime (NUNCA branco) |
| DS.Color.textPrimaryDark | #F7F5FF | texto em fundo escuro |
| DS.Color.textSecondaryDark | #A59EC0 | microcopy em fundo escuro |
| DS.Color.borderSubtle | white 8% | borda de card dark |
| DS.Radius.card 24, cardLarge 28, button 16 |
| DS.Motion.fast (0.14 easeOut), screen (0.28 timingCurve 0.2,0.8,0.2,1), reveal (0.5 easeOut) |
| DS.Space.xs 4, s 8, m 12, l 16, xl 24, xxl 32 |

Componentes: `DSPrimaryButtonStyle` (lime, texto textOnLime, altura 56, pressed scale 0.98 + escurece, disabled opacidade 0.4 sem sombra), `DSGhostButtonStyle`, `.dsCard(dark:)` (raio 24, borda 1px baixa opacidade, sombra suave 2 camadas), `DSMicroLabel` (12pt, caixa alta, tracking 0.4), `DSChip`. Privacidade: `PrivacyShield` — cobre o app com blur quando `scenePhase != .active` (app switcher).

## Regras gerais
- Um único CTA principal (lime) por tela; secundárias ghost/contorno.
- Vermelho/coral só para perigo/acusação/impostor; verde só sucesso; azul só informação.
- Nada de emoji de sistema na UI principal: usar SF Symbols consistentes (peso semibold, rendering hierarchical).
- Máx. 3 níveis tipográficos por tela; caixa alta só em micro-labels; `.monospacedDigit()` em timer/rodada/placar.
- Transições ≤ 280ms (fora do hold-to-reveal); microinterações 120–180ms; respeitar Reduce Motion.
- Contraste AA; alvos ≥ 44pt; CTA na zona do polegar; teste a 360pt de largura.

## Impostor — ritual pass-and-play (novo modo local "Passa o celular", 3–8 jogadores humanos; o modo com bots continua)
1. **Handoff "Entregue o celular para"**: fundo bgImmersive; micro-label "RODADA N · …"; chip "Tela protegida" (eye.slash); avatar 104pt com anel lime 3pt e glow roxo; nome 32pt bold; chip neutro ("Vez de ver a carta"), nunca o papel; nota "Ninguém mais deve olhar para a tela"; CTA "Estou pronto" (haptic leve). Entrada fade+scale 0.96→1 em 280ms.
2. **Carta secreta**: verso IDÊNTICO para todos (brandPurpleDeep + padrão + emblema + "Segure para ver seu papel" + cadeado). Hold-to-reveal: anel de progresso 500ms; ao completar, revela (fade/flip 180ms) + haptic médio; AO SOLTAR, volta ao verso instantaneamente. Agente: card claro, pill AGENTE lime, local 28pt bold, ícone do local, "Dê pistas sutis. Não seja óbvio." Impostor: card surfaceSpy com borda coral 45%, pill IMPOSTOR coral, "Você é o impostor", "Descubra o local sem ser pego." Rodapé: "Ocultar e continuar". Ao ir para segundo plano: forçar oculto.
3. **Rodada**: quem pergunta e quem responde com anel no avatar; timer radial discreto; "Já tenho um palpite!" com confirmação.
4. **Votação**: cards com estado selecionado inequívoco (check + elevação); confirmação; transição curta de revelação.
5. **Resultado**: micro-label "RESULTADO DA RODADA", badge de status, título ("Agentes venceram!" / "O impostor venceu!"), card resumo (avatar do impostor 72pt + pill IMPOSTOR, local correto, palpite do impostor certo/errado, placar "Agentes 2 · Impostor 1"), CTA "Próxima rodada" + ghost "Voltar ao lobby". Glow radial lime (vitória agentes) ou coral (vitória impostor); confete contido só em vitória, desligado em Reduce Motion. Casos de borda: sem maioria ("Ninguém foi acusado"), empate.

## Definition of Done
- Um CTA principal por tela; nenhum emoji de sistema; cards no mesmo sistema de raio/sombra/borda; telas de segredo com blur no app switcher; contraste AA; transições ≤ 350ms; resultado sempre responde: quem era o impostor, qual o local, o que acontece agora.
