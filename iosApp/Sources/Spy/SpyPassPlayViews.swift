import SwiftUI
import UIKit

// MARK: - Entrada: seletor de modo e lobby

/// Seletor "Contra bots" / "Passa o celular". Feito à mão: o `Picker` segmentado do sistema pinta o
/// segmento escolhido de branco, e o texto claro do tema escuro ficaria sem contraste.
struct SpyModeSegmented: View {
    @Binding var selection: SpyPlayMode
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: DS.Space.xs) {
            ForEach(SpyPlayMode.allCases) { mode in
                segment(mode)
            }
        }
        .padding(DS.Space.xs)
        .background(DS.Color.surfaceDark, in: RoundedRectangle(cornerRadius: DS.Radius.button, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: DS.Radius.button, style: .continuous)
                .strokeBorder(DS.Color.borderSubtle, lineWidth: 1)
        }
    }

    private func segment(_ mode: SpyPlayMode) -> some View {
        let selected = selection == mode
        return Button {
            withAnimation(reduceMotion ? nil : DS.Motion.fast) {
                selection = mode
            }
        } label: {
            HStack(spacing: DS.Space.xs) {
                // O check marca o escolhido além da cor, para quem não distingue o preenchimento.
                if selected {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.heavy))
                        .accessibilityHidden(true)
                }
                Text(mode.rawValue)
                    .font(.subheadline.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
                .foregroundStyle(selected ? DS.Color.textOnLime : DS.Color.textPrimaryDark)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(
                    selected ? DS.Color.accentLime : Color.clear,
                    in: RoundedRectangle(cornerRadius: DS.Radius.button - 4, style: .continuous)
                )
                .contentShape(RoundedRectangle(cornerRadius: DS.Radius.button - 4, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Lobby do modo "Passa o celular": de 3 a 8 nomes editáveis, todos no mesmo aparelho.
struct SpyPassLobbyForm: View {
    @ObservedObject var game: SpyPassPlayGame
    let onStart: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                DSMicroLabel("Jogadores · \(game.names.count) de \(SpyPassPlayGame.maxPlayers)")
                Text("De 3 a 8 pessoas, todas neste aparelho. Os nomes podem ser editados.")
                    .font(.subheadline)
                    .foregroundStyle(DS.Color.textSecondaryDark)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(game.names.indices, id: \.self) { index in
                nameRow(index)
            }
            Button {
                game.addPlayer()
            } label: {
                Label("Adicionar jogador", systemImage: "plus")
            }
            .buttonStyle(DSGhostButtonStyle())
            .disabled(game.names.count >= SpyPassPlayGame.maxPlayers)
            .padding(.top, DS.Space.xs)

            SpyDiscussionTimePicker(game: game)
                .padding(.top, DS.Space.s)

            Button {
                onStart()
            } label: {
                Text("Começar partida")
            }
            .buttonStyle(DSPrimaryButtonStyle())
            .disabled(game.names.count < SpyPassPlayGame.minPlayers)
            .padding(.top, DS.Space.s)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true, padding: DS.Space.l)
    }

    private func nameRow(_ index: Int) -> some View {
        HStack(spacing: DS.Space.s) {
            SpyPassAvatar(name: game.displayName(index), size: 36, colorIndex: index)
            TextField("Jogador \(index + 1)", text: nameBinding(index))
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .font(.body.weight(.semibold))
                .foregroundStyle(DS.Color.textPrimaryDark)
                .tint(DS.Color.accentLime)
                .padding(.horizontal, DS.Space.m)
                .frame(minHeight: 44)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: DS.Radius.button, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: DS.Radius.button, style: .continuous)
                        .strokeBorder(DS.Color.borderSubtle, lineWidth: 1)
                }
                .accessibilityLabel("Nome do jogador \(index + 1)")
            Button {
                game.removePlayer(at: index)
            } label: {
                Image(systemName: "minus.circle.fill")
                    .font(.title3)
                    .foregroundStyle(DS.Color.textSecondaryDark)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(game.names.count <= SpyPassPlayGame.minPlayers)
            .accessibilityLabel("Remover \(game.displayName(index))")
        }
    }

    /// Binding seguro: se a linha sumir durante uma atualização, não acessa um índice inexistente.
    private func nameBinding(_ index: Int) -> Binding<String> {
        Binding(
            get: { game.names.indices.contains(index) ? game.names[index] : "" },
            set: { newValue in
                guard game.names.indices.contains(index) else { return }
                game.names[index] = String(newValue.prefix(SpyPassPlayGame.maxNameLength))
            }
        )
    }
}

/// Tempo da discussão no lobby (7.18): 1, 2 ou 5 minutos, no mesmo desenho do seletor de modo.
struct SpyDiscussionTimePicker: View {
    @ObservedObject var game: SpyPassPlayGame
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.xs) {
            DSMicroLabel("Tempo de discussão")
            HStack(spacing: DS.Space.xs) {
                ForEach(SpyPassPlayGame.discussionChoices, id: \.self) { seconds in
                    option(seconds)
                }
            }
            .padding(DS.Space.xs)
            .background(DS.Color.surfaceDark, in: RoundedRectangle(cornerRadius: DS.Radius.button, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: DS.Radius.button, style: .continuous)
                    .strokeBorder(DS.Color.borderSubtle, lineWidth: 1)
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("spy-discussion-time")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func option(_ seconds: TimeInterval) -> some View {
        let selected = game.discussionSeconds == seconds
        return Button {
            withAnimation(reduceMotion ? nil : DS.Motion.fast) {
                game.chooseDiscussionSeconds(seconds)
            }
        } label: {
            HStack(spacing: DS.Space.xs) {
                // O check marca o escolhido além da cor, para quem não distingue o preenchimento.
                if selected {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.heavy))
                        .accessibilityHidden(true)
                }
                Text(Self.minutesText(seconds))
                    .font(.subheadline.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(selected ? DS.Color.textOnLime : DS.Color.textPrimaryDark)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(
                selected ? DS.Color.accentLime : Color.clear,
                in: RoundedRectangle(cornerRadius: DS.Radius.button - 4, style: .continuous)
            )
            .contentShape(RoundedRectangle(cornerRadius: DS.Radius.button - 4, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Self.spokenText(seconds))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("spy-discussion-time-\(Int(seconds))")
    }

    private static func minutesText(_ seconds: TimeInterval) -> String {
        "\(Int(seconds) / 60) min"
    }

    private static func spokenText(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds) / 60
        return minutes == 1 ? "1 minuto" : "\(minutes) minutos"
    }
}

// MARK: - Partida em tela cheia

/// Partida do modo "Passa o celular". Cada etapa mostra só o que a pessoa da vez pode ver.
struct SpyPassPlayView: View {
    @ObservedObject var game: SpyPassPlayGame
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var showExitConfirm = false

    /// Sair no meio da rodada pede confirmação; no resultado, sai direto.
    private var isMidGame: Bool { game.stage != .result }

    var body: some View {
        NavigationStack {
            ZStack {
                SpyPassBackdrop(glow: backdropGlow)
                stage
                    .id(game.stage)
            }
            .navigationTitle("Passa o celular")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DS.Color.bgImmersive, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Sair") { requestExit() }
                }
            }
            .confirmationDialog("Sair da partida?", isPresented: $showExitConfirm, titleVisibility: .visible) {
                Button("Sair e perder a partida", role: .destructive) { dismiss() }
                Button("Continuar jogando", role: .cancel) {}
            } message: {
                Text("A partida atual será perdida.")
            }
        }
        .interactiveDismissDisabled(isMidGame)
        .preferredColorScheme(.dark)
        .overlay {
            // Com o app em segundo plano (troca de apps), a tela de segredo não aparece no preview.
            if scenePhase != .active {
                DS.Color.bgImmersive.ignoresSafeArea()
            }
        }
        .spyKeepsScreenAwake()
    }

    @ViewBuilder private var stage: some View {
        switch game.stage {
        case .lobby:
            EmptyView()
        case .handoff(let index):
            SpyPassPage {
                SpyHandoffView(game: game, index: index)
            }
        case .secret(let index):
            SpySecretStage(game: game, index: index)
                .padding(DS.Space.xl)
                .frame(maxWidth: DesignSystem.Metric.contentMaxWidth, maxHeight: .infinity)
                .frame(maxWidth: .infinity)
        case .discussion:
            SpyPassPage {
                SpyDiscussionStage(game: game)
            }
        case .vote:
            SpyPassPage {
                SpyVoteStage(game: game)
            }
        case .guess:
            SpyPassPage {
                SpyGuessStage(game: game)
            }
        case .result:
            SpyPassPage {
                SpyPassResultStage(game: game, onLobby: { dismiss() })
            }
        }
    }

    private func requestExit() {
        if isMidGame {
            showExitConfirm = true
        } else {
            dismiss()
        }
    }

    /// Glow do fundo: lime quando os agentes vencem, coral quando o impostor vence; roxo nas demais etapas.
    private var backdropGlow: Color {
        guard game.stage == .result, let agentsWin = game.outcome?.agentsWin else {
            return DS.Color.brandPurpleDeep
        }
        return agentsWin ? DS.Color.accentLime : DS.Color.accentCoral
    }
}

/// Página com rolagem, centralizada na largura de leitura.
private struct SpyPassPage<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ScrollView {
            content
                .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                .padding(DS.Space.xl)
                .frame(maxWidth: .infinity)
        }
    }
}

/// Fundo escuro com um halo de cor no topo.
private struct SpyPassBackdrop: View {
    let glow: Color

    var body: some View {
        ZStack {
            DS.Color.bgImmersive
            RadialGradient(colors: [glow.opacity(0.35), .clear], center: .top, startRadius: 20, endRadius: 460)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

// MARK: - Etapa: entrega do celular

/// Diz quem deve pegar o aparelho, sem revelar nada sobre o papel.
private struct SpyHandoffView: View {
    @ObservedObject var game: SpyPassPlayGame
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        VStack(spacing: DS.Space.l) {
            DSMicroLabel("Rodada \(game.round) · Jogador \(index + 1) de \(game.playerCount)")
            DSProtectedChip()
            Text("Entregue o celular para")
                .font(.system(.headline, design: .rounded, weight: .semibold))
                .foregroundStyle(DS.Color.textSecondaryDark)
                .padding(.top, DS.Space.l)
            SpyPassAvatar(name: game.displayName(index), size: 104, ring: DS.Color.accentLime, ringWidth: 3, glow: true, colorIndex: index)
                .padding(.vertical, DS.Space.m)
            Text(game.displayName(index))
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .foregroundStyle(DS.Color.textPrimaryDark)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
            DSChip("Vez de ver a carta", systemImage: "hand.raised.fill")
            Text("Ninguém mais deve olhar para a tela")
                .font(.subheadline)
                .foregroundStyle(DS.Color.textSecondaryDark)
                .multilineTextAlignment(.center)
                .padding(.top, DS.Space.s)
            if game.showsHandoffRules {
                // Resumo de regras só na primeira rodada, para quem entra tarde na mesa (7.20).
                VStack(alignment: .leading, spacing: DS.Space.s) {
                    ForEach(SpyPassPlayGame.handoffRules, id: \.self) { rule in
                        Text(rule)
                            .font(.subheadline)
                            .foregroundStyle(DS.Color.textSecondaryDark)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .dsCard(dark: true, padding: DS.Space.l)
                .padding(.top, DS.Space.m)
                .accessibilityIdentifier("spy-handoff-rules")
            }
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                game.readyToSee(index)
            } label: {
                Text("Estou pronto")
            }
            .buttonStyle(DSPrimaryButtonStyle())
            .padding(.top, DS.Space.l)
        }
        .frame(maxWidth: .infinity)
        .opacity(appeared ? 1 : 0)
        .scaleEffect(appeared ? 1 : 0.96)
        .onAppear {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.28)) {
                appeared = true
            }
        }
    }
}

// MARK: - Etapa: carta secreta

/// Carta secreta: o verso é igual para todos; a face só aparece enquanto o dedo segura a carta.
private struct SpySecretStage: View {
    @ObservedObject var game: SpyPassPlayGame
    let index: Int

    var body: some View {
        VStack(spacing: DS.Space.l) {
            DSMicroLabel("Seu papel · \(game.displayName(index))")
            Spacer(minLength: 0)
            SpySecretHoldCard(
                isImpostor: game.isImpostor(index),
                location: game.location,
                name: game.displayName(index)
            )
            Spacer(minLength: 0)
            Button {
                game.hideAndContinue(index)
            } label: {
                Text("Ocultar e continuar")
            }
            .buttonStyle(DSPrimaryButtonStyle())
        }
        .frame(maxWidth: .infinity)
    }
}

/// Carta que só mostra o papel enquanto o dedo a segura (0,5 s para abrir). Ao soltar, esconde na hora.
struct SpySecretHoldCard: View {
    let isImpostor: Bool
    let location: SpyLocation
    let name: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var revealed = false
    @State private var pressing = false
    @State private var progress: Double = 0
    @State private var holdTask: Task<Void, Never>?
    @State private var revealTick = 0

    /// Tempo de segurar até a carta abrir.
    private static let holdNanoseconds: UInt64 = 500_000_000
    /// Tempo com a carta aberta quando o VoiceOver pede "mostrar papel".
    private static let assistiveNanoseconds: UInt64 = 3_000_000_000

    var body: some View {
        SpySecretCardSurface(
            revealed: revealed,
            isImpostor: isImpostor,
            location: location,
            backCaption: "Segure para ver seu papel",
            progress: progress
        )
        .contentShape(RoundedRectangle(cornerRadius: DS.Radius.cardLarge, style: .continuous))
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in beginHold() }
                .onEnded { _ in endHold() }
        )
        .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: revealed)
        .sensoryFeedback(.impact(weight: .medium), trigger: revealTick)
        .onChange(of: scenePhase) { _, newPhase in
            // Fora do app (troca de apps, bloqueio), a carta volta a ficar escondida.
            if newPhase != .active { endHold() }
        }
        .onDisappear { endHold() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(revealed ? faceLabel : "Carta virada. \(name), segure para ver seu papel.")
        .accessibilityHint("Mantenha pressionado para ver. Solte para esconder.")
        .accessibilityAction(named: "Mostrar papel por 3 segundos") {
            showBriefly()
        }
    }

    private var faceLabel: String {
        isImpostor
            ? "Você é o impostor. Descubra o local sem ser pego."
            : "Agente. Local: \(location.name). Dê pistas sutis."
    }

    private func beginHold() {
        guard !pressing else { return }
        pressing = true
        withAnimation(reduceMotion ? nil : .linear(duration: 0.5)) {
            progress = 1
        }
        holdTask?.cancel()
        holdTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: Self.holdNanoseconds)
            guard !Task.isCancelled, pressing else { return }
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) {
                revealed = true
            }
            revealTick += 1
        }
    }

    /// Soltou o dedo (ou saiu de cena): esconde sem animação.
    private func endHold() {
        holdTask?.cancel()
        holdTask = nil
        pressing = false
        hideInstantly()
    }

    private func hideInstantly() {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            revealed = false
            progress = 0
        }
    }

    private func showBriefly() {
        holdTask?.cancel()
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) {
            revealed = true
        }
        revealTick += 1
        holdTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: Self.assistiveNanoseconds)
            guard !Task.isCancelled, !pressing else { return }
            hideInstantly()
        }
    }
}

/// Carta secreta sem gesto próprio: verso igual para todos os papéis; a face aparece quando `revealed`.
/// Usada pelo modo "Passa o celular" (com o gesto de segurar) e pelo modo contra bots (com toque).
struct SpySecretCardSurface: View {
    let revealed: Bool
    let isImpostor: Bool
    let location: SpyLocation
    let backCaption: String
    var progress: Double = 0

    var body: some View {
        ZStack {
            if revealed {
                face
                    .transition(.opacity)
            } else {
                SpySecretBack(caption: backCaption, progress: progress)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 320)
        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.cardLarge, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: DS.Radius.cardLarge, style: .continuous)
                .strokeBorder(DS.Color.borderSubtle, lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.45), radius: 24, y: 12)
    }

    @ViewBuilder private var face: some View {
        if isImpostor {
            SpyImpostorFace()
        } else {
            SpyAgentFace(location: location)
        }
    }
}

/// Verso da carta: roxo profundo, padrão de pontos, emblema e um anel de progresso para o gesto.
private struct SpySecretBack: View {
    let caption: String
    var progress: Double = 0

    var body: some View {
        ZStack {
            DS.Color.brandPurpleDeep
            SpyDotPattern()
            VStack(spacing: DS.Space.l) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.15), lineWidth: 4)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(DS.Color.accentLime, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Image(systemName: "theatermasks.fill")
                        .font(.system(size: 44, weight: .semibold))
                        .foregroundStyle(DS.Color.textPrimaryDark)
                }
                .frame(width: 112, height: 112)
                .background(Circle().fill(DS.Color.brandPurple.opacity(0.35)))
                .accessibilityHidden(true)
                Text(caption)
                    .font(.system(.headline, design: .rounded, weight: .bold))
                    .foregroundStyle(DS.Color.textPrimaryDark)
                    .multilineTextAlignment(.center)
            }
            .padding(DS.Space.xl)
        }
        .overlay(alignment: .topTrailing) {
            Image(systemName: "lock.fill")
                .font(.headline)
                .foregroundStyle(DS.Color.textPrimaryDark.opacity(0.8))
                .padding(DS.Space.l)
                .accessibilityHidden(true)
        }
    }
}

/// Padrão de pontos discreto sobre o verso da carta.
private struct SpyDotPattern: View {
    var body: some View {
        Canvas { context, size in
            let step: CGFloat = 20
            let dot: CGFloat = 2.5
            var y: CGFloat = step / 2
            while y < size.height {
                var x: CGFloat = step / 2
                while x < size.width {
                    let rect = CGRect(x: x, y: y, width: dot, height: dot)
                    context.fill(Path(ellipseIn: rect), with: .color(DS.Color.brandPurple.opacity(0.6)))
                    x += step
                }
                y += step
            }
        }
        .accessibilityHidden(true)
    }
}

/// Face do agente: card claro, pill AGENTE em lime, local em destaque e a dica de jogo.
private struct SpyAgentFace: View {
    let location: SpyLocation

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            SpyPassPill(text: "AGENTE", fill: DS.Color.accentLime, textColor: DS.Color.textOnLime)
            Spacer(minLength: DS.Space.s)
            Image(systemName: location.symbol)
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(DS.Color.brandPurple)
                .accessibilityHidden(true)
            Text(location.name)
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(DS.Color.textOnLime)
                .fixedSize(horizontal: false, vertical: true)
            Text("Dê pistas sutis. Não seja óbvio.")
                .font(.body)
                .foregroundStyle(DS.Color.textOnLime.opacity(0.75))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(DS.Space.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(DS.Color.surfaceLight)
    }
}

/// Face do impostor: superfície escura, borda coral e a pill IMPOSTOR. Não mostra o local.
private struct SpyImpostorFace: View {
    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            SpyPassPill(text: "IMPOSTOR", fill: DS.Color.accentCoral, textColor: DS.Color.textOnLime)
            Spacer(minLength: DS.Space.s)
            Image(systemName: "eye.slash.fill")
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(DS.Color.accentCoral)
                .accessibilityHidden(true)
            Text("Você é o impostor")
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(DS.Color.textPrimaryDark)
                .fixedSize(horizontal: false, vertical: true)
            Text("Descubra o local sem ser pego.")
                .font(.body)
                .foregroundStyle(DS.Color.textSecondaryDark)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(DS.Space.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(DS.Color.surfaceSpy)
        .overlay {
            RoundedRectangle(cornerRadius: DS.Radius.cardLarge, style: .continuous)
                .strokeBorder(DS.Color.accentCoral.opacity(0.45), lineWidth: 1.5)
        }
    }
}

/// Pílula de rótulo (AGENTE, IMPOSTOR).
private struct SpyPassPill: View {
    let text: String
    let fill: Color
    let textColor: Color

    var body: some View {
        Text(text)
            .font(.system(.caption, design: .rounded, weight: .heavy))
            .tracking(0.6)
            .foregroundStyle(textColor)
            .padding(.horizontal, DS.Space.m)
            .padding(.vertical, DS.Space.xs)
            .background(fill, in: Capsule())
    }
}

// MARK: - Etapa: discussão

/// Quem pergunta primeiro, um cronômetro discreto e o botão para votar (com confirmação).
private struct SpyDiscussionStage: View {
    @ObservedObject var game: SpyPassPlayGame
    @State private var confirming = false

    var body: some View {
        VStack(spacing: DS.Space.l) {
            DSMicroLabel("Rodada \(game.round) · Discussão")
            Text("Hora de conversar")
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(DS.Color.textPrimaryDark)
                .multilineTextAlignment(.center)
            SpyTimerRing(
                start: game.discussionStart ?? Date(),
                duration: game.discussionSeconds
            )
            .padding(.vertical, DS.Space.s)
            askerCard
            Text("Façam perguntas em voz alta. Quem sabe o local não deve entregá-lo de bandeja.")
                .font(.subheadline)
                .foregroundStyle(DS.Color.textSecondaryDark)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                confirming = true
            } label: {
                Text("Ir para votação")
            }
            .buttonStyle(DSPrimaryButtonStyle())
            .padding(.top, DS.Space.s)
        }
        .frame(maxWidth: .infinity)
        .confirmationDialog("Ir para a votação?", isPresented: $confirming, titleVisibility: .visible) {
            Button("Ir para a votação") {
                game.beginVote()
            }
            Button("Continuar conversando", role: .cancel) {}
        } message: {
            Text("Depois da votação, a rodada termina.")
        }
    }

    private var askerCard: some View {
        HStack(spacing: DS.Space.m) {
            SpyPassAvatar(
                name: game.displayName(game.firstAskerIndex),
                size: 56,
                ring: DS.Color.accentLime,
                ringWidth: 2.5,
                colorIndex: game.firstAskerIndex
            )
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                DSMicroLabel("Pergunta primeiro")
                Text(game.displayName(game.firstAskerIndex))
                    .font(.title3.weight(.bold))
                    .foregroundStyle(DS.Color.textPrimaryDark)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true, padding: DS.Space.l)
    }
}

/// Cronômetro radial: o anel esvazia e o tempo restante usa dígitos de largura fixa.
private struct SpyTimerRing: View {
    let start: Date
    let duration: TimeInterval

    var body: some View {
        TimelineView(.periodic(from: start, by: 1)) { context in
            let remaining = max(0, duration - context.date.timeIntervalSince(start))
            let fraction = duration > 0 ? remaining / duration : 0
            let seconds = Int(remaining.rounded(.up))
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.12), lineWidth: 6)
                Circle()
                    .trim(from: 0, to: fraction)
                    .stroke(DS.Color.accentLime, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 2) {
                    Text("\(SpyTimerRing.twoDigits(seconds / 60)):\(SpyTimerRing.twoDigits(seconds % 60))")
                        .font(.system(.title, design: .rounded, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(DS.Color.textPrimaryDark)
                    Text(remaining > 0 ? "restantes" : "tempo esgotado")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(DS.Color.textSecondaryDark)
                }
            }
            .frame(width: 132, height: 132)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Tempo da discussão")
            .accessibilityValue(
                remaining > 0
                    ? "\(seconds / 60) minutos e \(seconds % 60) segundos restantes"
                    : "Tempo esgotado"
            )
        }
    }

    private static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }
}

// MARK: - Etapa: votação

/// Votação em grupo: uma pessoa (ou ninguém) é escolhida na tela e confirmada.
private struct SpyVoteStage: View {
    @ObservedObject var game: SpyPassPlayGame
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selected: SpyVoteChoice?
    @State private var submitting = false

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            DSMicroLabel("Rodada \(game.round) · Votação")
            Text("Quem é o impostor?")
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(DS.Color.textPrimaryDark)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text("O grupo vota em uma pessoa só. Se ninguém for acusado, o impostor escapa.")
                .font(.subheadline)
                .foregroundStyle(DS.Color.textSecondaryDark)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(game.names.indices, id: \.self) { index in
                voteCard(
                    .player(index),
                    title: game.displayName(index),
                    avatarName: game.displayName(index),
                    colorIndex: index
                )
            }
            voteCard(.nobody, title: "Ninguém foi acusado", avatarName: nil)
            Button {
                confirm()
            } label: {
                Text(submitting ? "Voto registrado" : "Confirmar voto")
            }
            .buttonStyle(DSPrimaryButtonStyle())
            .disabled(selected == nil || submitting)
            .padding(.top, DS.Space.s)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sensoryFeedback(.selection, trigger: selected)
    }

    private func voteCard(_ choice: SpyVoteChoice, title: String, avatarName: String?, colorIndex: Int = 0) -> some View {
        let isSelected = selected == choice
        return Button {
            guard !submitting else { return }
            selected = choice
        } label: {
            HStack(spacing: DS.Space.m) {
                if let avatarName {
                    SpyPassAvatar(name: avatarName, size: 44, colorIndex: colorIndex)
                } else {
                    Image(systemName: "person.fill.questionmark")
                        .font(.title3)
                        .foregroundStyle(DS.Color.textSecondaryDark)
                        .frame(width: 44, height: 44)
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(.headline)
                    .foregroundStyle(DS.Color.textPrimaryDark)
                    .lineLimit(2)
                Spacer(minLength: DS.Space.s)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(isSelected ? DS.Color.accentLime : DS.Color.textSecondaryDark)
                    .accessibilityHidden(true)
            }
            .padding(DS.Space.m)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                isSelected ? DS.Color.surfaceSpy : DS.Color.surfaceDark,
                in: RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                    .strokeBorder(
                        isSelected ? DS.Color.accentLime : DS.Color.borderSubtle,
                        lineWidth: isSelected ? 2 : 1
                    )
            }
            .shadow(
                color: isSelected ? DS.Color.accentLime.opacity(0.22) : Color.black.opacity(0.3),
                radius: isSelected ? 18 : 6,
                y: isSelected ? 8 : 3
            )
            .scaleEffect(isSelected ? 1.02 : 1)
        }
        .buttonStyle(.plain)
        .animation(reduceMotion ? nil : DS.Motion.fast, value: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityLabel(isSelected ? "\(title), selecionado" : title)
    }

    /// Um instante com o voto marcado antes de encerrar a votação, para a escolha ficar visível.
    private func confirm() {
        guard let choice = selected, !submitting else { return }
        submitting = true
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 250_000_000)
            game.submitVote(choice)
        }
    }
}

// MARK: - Etapa: último palpite do impostor

/// Impostor descoberto: uma chance de chutar o local entre 8 opções.
private struct SpyGuessStage: View {
    @ObservedObject var game: SpyPassPlayGame
    @State private var picked: SpyLocation?

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            DSMicroLabel("Última chance")
            Text("\(game.impostorName) era o impostor")
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(DS.Color.textPrimaryDark)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text("Escolha o local. Se acertar, o impostor vence. Se errar, os agentes vencem.")
                .font(.subheadline)
                .foregroundStyle(DS.Color.textSecondaryDark)
                .fixedSize(horizontal: false, vertical: true)
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: DS.Space.s),
                    GridItem(.flexible(), spacing: DS.Space.s)
                ],
                spacing: DS.Space.s
            ) {
                ForEach(game.guessChoices) { location in
                    locationTile(location)
                }
            }
            Button {
                if let picked {
                    game.submitGuess(picked)
                }
            } label: {
                Text("Confirmar palpite")
            }
            .buttonStyle(DSPrimaryButtonStyle())
            .disabled(picked == nil)
            .padding(.top, DS.Space.s)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sensoryFeedback(.selection, trigger: picked)
    }

    private func locationTile(_ location: SpyLocation) -> some View {
        let isSelected = picked?.id == location.id
        return Button {
            picked = location
        } label: {
            VStack(spacing: DS.Space.s) {
                Image(systemName: location.symbol)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(isSelected ? DS.Color.accentLime : DS.Color.textPrimaryDark)
                    .accessibilityHidden(true)
                Text(location.name)
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(DS.Color.textPrimaryDark)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(DS.Space.s)
            .frame(maxWidth: .infinity, minHeight: 88)
            .background(
                isSelected ? DS.Color.surfaceSpy : DS.Color.surfaceDark,
                in: RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                    .strokeBorder(
                        isSelected ? DS.Color.accentLime : DS.Color.borderSubtle,
                        lineWidth: isSelected ? 2 : 1
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(location.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Etapa: resultado da rodada

/// Resultado: quem era o impostor, o local, o palpite, o placar e o que acontece agora.
private struct SpyPassResultStage: View {
    @ObservedObject var game: SpyPassPlayGame
    let onLobby: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hapticTick = 0

    var body: some View {
        if let outcome = game.outcome {
            content(outcome)
        }
    }

    private func content(_ outcome: SpyPassOutcome) -> some View {
        let agentsWin = outcome.agentsWin
        let status = statusStyle(outcome)
        return VStack(alignment: .leading, spacing: DS.Space.l) {
            VStack(alignment: .leading, spacing: DS.Space.s) {
                DSMicroLabel("Resultado da rodada")
                SpyPassStatusBadge(text: status.text, icon: status.icon, tint: status.tint)
                Text(agentsWin ? "Agentes venceram!" : "O impostor venceu!")
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .foregroundStyle(DS.Color.textPrimaryDark)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(summaryLine(outcome))
                    .font(.body)
                    .foregroundStyle(DS.Color.textSecondaryDark)
                    .fixedSize(horizontal: false, vertical: true)
            }
            summaryCard(outcome)
            scoreCard
            Text("Próxima rodada: novo local e novo impostor.")
                .font(.subheadline)
                .foregroundStyle(DS.Color.textSecondaryDark)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                game.startRound()
            } label: {
                Text("Próxima rodada")
            }
            .buttonStyle(DSPrimaryButtonStyle())
            Button {
                onLobby()
            } label: {
                Text("Voltar ao lobby")
            }
            .buttonStyle(DSGhostButtonStyle())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay {
            if agentsWin && !reduceMotion {
                SpyConfettiView()
            }
        }
        .sensoryFeedback(agentsWin ? .success : .warning, trigger: hapticTick)
        .onAppear {
            hapticTick += 1
            UIAccessibility.post(
                notification: .announcement,
                argument: agentsWin ? "Agentes venceram." : "O impostor venceu."
            )
        }
    }

    private func statusStyle(_ outcome: SpyPassOutcome) -> (text: String, icon: String, tint: Color) {
        switch outcome {
        case .caughtGuessedWrong:
            return ("Impostor descoberto", "checkmark.seal.fill", DS.Color.accentLime)
        case .caughtGuessedRight:
            return ("Palpite certo", "scope", DS.Color.accentCoral)
        case .accusedInnocent:
            return ("Impostor escapou", "eye.slash.fill", DS.Color.accentCoral)
        case .nobodyAccused:
            return ("Ninguém foi acusado", "eye.slash.fill", DS.Color.accentCoral)
        }
    }

    private func summaryLine(_ outcome: SpyPassOutcome) -> String {
        switch outcome {
        case .caughtGuessedWrong:
            return "\(game.impostorName) foi descoberto e errou o local."
        case .caughtGuessedRight:
            return "\(game.impostorName) foi descoberto, mas acertou o local."
        case .accusedInnocent(let index):
            return "A mesa acusou \(game.displayName(index)), que era agente. O impostor escapou."
        case .nobodyAccused:
            return "Ninguém foi acusado. O impostor escapou."
        }
    }

    private func summaryCard(_ outcome: SpyPassOutcome) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            HStack(spacing: DS.Space.m) {
                SpyPassAvatar(name: game.impostorName, size: 72, ring: DS.Color.accentCoral, ringWidth: 2.5, colorIndex: game.impostorIndex)
                VStack(alignment: .leading, spacing: DS.Space.xs) {
                    SpyPassPill(text: "IMPOSTOR", fill: DS.Color.accentCoral, textColor: DS.Color.textOnLime)
                    Text(game.impostorName)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(DS.Color.textPrimaryDark)
                        .lineLimit(2)
                }
                Spacer(minLength: 0)
            }
            Rectangle()
                .fill(DS.Color.borderSubtle)
                .frame(height: 1)
            infoRow(icon: game.location.symbol, title: "Local", value: game.location.name)
            infoRow(icon: "scope", title: "Palpite do impostor", value: guessLine(outcome))
            infoRow(icon: "person.fill.questionmark", title: "Acusação", value: accusationLine(outcome))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true, padding: DS.Space.l)
    }

    private func infoRow(icon: String, title: String, value: String) -> some View {
        HStack(alignment: .top, spacing: DS.Space.m) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(DS.Color.textPrimaryDark)
                .frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(DS.Color.textSecondaryDark)
                Text(value)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(DS.Color.textPrimaryDark)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private func guessLine(_ outcome: SpyPassOutcome) -> String {
        switch outcome {
        case .caughtGuessedRight:
            return "\(game.guessedLocation?.name ?? "Local") · acertou"
        case .caughtGuessedWrong:
            return "\(game.guessedLocation?.name ?? "Local") · errou"
        case .accusedInnocent, .nobodyAccused:
            return "Não chegou a chutar"
        }
    }

    private func accusationLine(_ outcome: SpyPassOutcome) -> String {
        switch outcome {
        case .caughtGuessedWrong, .caughtGuessedRight:
            return "Acertaram: \(game.impostorName)"
        case .accusedInnocent(let index):
            return "\(game.displayName(index)) era agente"
        case .nobodyAccused:
            return "Ninguém foi acusado"
        }
    }

    private var scoreCard: some View {
        VStack(alignment: .leading, spacing: DS.Space.xs) {
            DSMicroLabel("Placar da partida")
            Text("Agentes \(game.agentsScore) · Impostor \(game.impostorScore)")
                .font(.system(.title2, design: .rounded, weight: .bold))
                .foregroundStyle(DS.Color.textPrimaryDark)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true, padding: DS.Space.l)
        .accessibilityElement(children: .combine)
    }
}

/// Selo de status do resultado (ex.: "Impostor descoberto").
private struct SpyPassStatusBadge: View {
    let text: String
    let icon: String
    let tint: Color

    var body: some View {
        HStack(spacing: DS.Space.xs) {
            Image(systemName: icon)
                .accessibilityHidden(true)
            Text(text)
        }
        .font(.subheadline.weight(.bold))
        .foregroundStyle(DS.Color.textOnLime)
        .padding(.horizontal, DS.Space.m)
        .padding(.vertical, DS.Space.xs)
        .background(tint, in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Peças compartilhadas

/// Paleta calma das peças de jogador, por posição (até 8). Sem vermelho nem verde: essas cores ficam para impostor e sucesso.
private enum SpyAvatarPalette {
    static let hexes: [UInt32] = [
        0x6D4AB8, // violeta
        0x2F5FB3, // azul
        0x0F766E, // petróleo
        0xB45309, // âmbar
        0xA33F8F, // ameixa
        0x475569, // ardósia
        0x92622B, // castanho
        0x7C5E10  // ocre
    ]

    static func color(at index: Int) -> Color {
        let hex = hexes[index % hexes.count]
        return Color(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// Avatar com a letra inicial do nome; em "Jogador N", o número. Com `ring`, ganha um anel; com `glow`, um halo.
/// `colorIndex` é a posição do jogador e escolhe a cor da peça.
struct SpyPassAvatar: View {
    let name: String
    var size: CGFloat = 104
    var ring: Color?
    var ringWidth: CGFloat = 3
    var glow = false
    var colorIndex = 0

    private var label: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let defaultPrefix = "Jogador "
        if trimmed.hasPrefix(defaultPrefix) {
            let number = trimmed.dropFirst(defaultPrefix.count).trimmingCharacters(in: .whitespaces)
            if !number.isEmpty, number.allSatisfy({ $0.isNumber }) {
                return number
            }
        }
        return String(trimmed.prefix(1)).uppercased()
    }

    private var tint: Color {
        SpyAvatarPalette.color(at: colorIndex)
    }

    var body: some View {
        ZStack {
            if glow {
                Circle()
                    .fill(tint.opacity(0.55))
                    .frame(width: size * 1.35, height: size * 1.35)
                    .blur(radius: size * 0.22)
            }
            if let ring {
                Circle()
                    .strokeBorder(ring, lineWidth: ringWidth)
                    .frame(width: size + ringWidth * 2 + 8, height: size + ringWidth * 2 + 8)
            }
            Circle()
                .fill(tint)
                .frame(width: size, height: size)
                .overlay {
                    Text(label)
                        .font(.system(size: size * 0.42, weight: .heavy, design: .rounded))
                        .foregroundStyle(DS.Color.textPrimaryDark)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
        }
        .accessibilityHidden(true)
    }
}

/// Confete contido: poucas peças que caem uma vez. Só aparece em vitória dos agentes e nunca com "Reduzir movimento".
struct SpyConfettiView: View {
    private struct Piece: Identifiable {
        let id = UUID()
        let x: CGFloat
        let color: Color
        let delay: Double
        let duration: Double
        let spin: Double
    }

    @State private var pieces: [Piece] = SpyConfettiView.makePieces()
    @State private var falling = false

    private static func makePieces() -> [Piece] {
        let colors: [Color] = [DS.Color.accentLime, DS.Color.textPrimaryDark, DS.Color.brandPurple]
        return (0..<24).map { _ in
            Piece(
                x: CGFloat.random(in: 0.04...0.96),
                color: colors.randomElement() ?? DS.Color.accentLime,
                delay: Double.random(in: 0...0.4),
                duration: Double.random(in: 1.8...2.6),
                spin: Double.random(in: 180...540)
            )
        }
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(pieces) { piece in
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(piece.color)
                        .frame(width: 7, height: 11)
                        .rotationEffect(.degrees(falling ? piece.spin : 0))
                        .position(
                            x: geo.size.width * piece.x,
                            y: falling ? geo.size.height + 40 : -20
                        )
                        .animation(.easeIn(duration: piece.duration).delay(piece.delay), value: falling)
                }
            }
        }
        .onAppear {
            falling = true
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
