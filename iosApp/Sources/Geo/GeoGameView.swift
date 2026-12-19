import SwiftUI
import UIKit

struct GeoGameView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @AppStorage("geo.best") private var best = 0
    @AppStorage("geo.streak") private var streak = 0

    private enum Phase: Equatable {
        case setup, playing, finished
    }

    @State private var phase = Phase.setup
    @State private var kind = GeoKind.country
    @State private var difficulty = GeoDifficulty.normal
    @State private var deck: [GeoPlace] = []
    @State private var roundIndex = 0
    @State private var cluesShown = 1
    @State private var misses = 0
    @State private var triedIDs: Set<String> = []
    @State private var options: [GeoPlace] = []
    @State private var solved = false
    @State private var results: [GeoRoundResult] = []
    @State private var newRecord = false
    @State private var feedback = ""
    @State private var searchText = ""
    @State private var showRules = false
    @State private var successCount = 0
    @State private var missCount = 0

    private var currentPlace: GeoPlace? {
        deck.indices.contains(roundIndex) ? deck[roundIndex] : nil
    }

    private var currentClueCount: Int {
        currentPlace?.clues.count ?? 0
    }

    private var isLastRound: Bool {
        roundIndex + 1 >= deck.count
    }

    private var matchTotal: Int {
        results.reduce(0) { $0 + $1.points }
    }

    private var livePoints: Int {
        GeoRules.points(cluesUsed: cluesShown, wrongGuesses: misses)
    }

    private var hasStats: Bool {
        best > 0 || streak > 0
    }

    var body: some View {
        NavigationStack {
            DSDecorativeBackground {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        content
                    }
                    .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                    .padding(20)
                    .frame(maxWidth: .infinity)
                    .animation(reduceMotion ? nil : .snappy(duration: 0.3), value: phase)
                    .animation(reduceMotion ? nil : .snappy(duration: 0.3), value: solved)
                    .animation(reduceMotion ? nil : .snappy(duration: 0.3), value: cluesShown)
                    .sensoryFeedback(.success, trigger: successCount)
                    .sensoryFeedback(.error, trigger: missCount)
                    .sensoryFeedback(.selection, trigger: cluesShown)
                }
            }
            .navigationTitle("Descubra o lugar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Sair") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showRules = true
                    } label: {
                        Image(systemName: "questionmark.circle")
                    }
                    .accessibilityLabel("Como jogar")
                }
            }
            .sheet(isPresented: $showRules) {
                GeoRulesSheet()
            }
        }
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .setup: setup
        case .playing: playing
        case .finished: finished
        }
    }

    // MARK: Preparação

    private var setup: some View {
        VStack(alignment: .leading, spacing: 18) {
            introCard
            kindCard
            difficultyCard
            if hasStats {
                statTiles
            }
            Button {
                startMatch()
            } label: {
                Label("Começar partida", systemImage: "map.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
    }

    private var introCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Novo desafio", systemImage: "globe.americas.fill")
                .font(.caption.weight(.black))
                .foregroundStyle(DesignSystem.Palette.accent)
            Text("Descubra o lugar secreto")
                .font(.system(.title, design: .rounded, weight: .black))
                .accessibilityAddTraits(.isHeader)
            Text("As pistas aparecem uma de cada vez, do vago ao específico. Quanto menos pistas você usar, mais pontos ganha.")
                .foregroundStyle(.secondary)
        }
        .dsCard()
    }

    private var kindCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("O que adivinhar")
                .font(.headline)
            Picker("O que adivinhar", selection: $kind) {
                ForEach(GeoKind.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.segmented)
        }
        .dsCard()
    }

    private var difficultyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Dificuldade")
                .font(.headline)
            Picker("Dificuldade", selection: $difficulty) {
                ForEach(GeoDifficulty.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.segmented)
            Text(difficulty.summary)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .dsCard()
    }

    private var statTiles: some View {
        HStack(spacing: 10) {
            statTile("\(best)", "melhor partida")
            statTile("\(streak)", "sequência")
        }
    }

    private func statTile(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title2.weight(.black))
                .foregroundStyle(DesignSystem.Palette.accent)
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // MARK: Partida

    @ViewBuilder private var playing: some View {
        if let place = currentPlace {
            roundHeader
            clueCard(place)
            if !solved {
                revealButton
            }
            feedbackView
            if solved {
                solvedCard(place)
            } else {
                answerSection
            }
        }
    }

    private var roundHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("Lugar \(roundIndex + 1) de \(deck.count)")
                    .font(.headline)
                Spacer(minLength: 8)
                Text("\(matchTotal) pontos")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(DesignSystem.Palette.amber)
            }
            ProgressView(value: Double(roundIndex), total: Double(max(deck.count, 1)))
                .tint(DesignSystem.Palette.accent)
                .accessibilityLabel("Progresso da partida")
                .accessibilityValue("Lugar \(roundIndex + 1) de \(deck.count)")
        }
    }

    private func clueCard(_ place: GeoPlace) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Pistas \(cluesShown) de \(place.clues.count)", systemImage: "lightbulb.fill")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(DesignSystem.Palette.accent)
            ForEach(Array(place.clues.prefix(cluesShown).enumerated()), id: \.offset) { item in
                clueRow(number: item.offset + 1, text: item.element)
            }
        }
        .dsCard()
    }

    private func clueRow(number: Int, text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(number)")
                .font(.caption.weight(.black))
                .foregroundStyle(DesignSystem.Palette.onBright)
                .frame(minWidth: 26, minHeight: 26)
                .background(DesignSystem.Palette.lime, in: Circle())
            Text(text)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
        }
        .transition(.opacity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Pista \(number): \(text)")
    }

    private var revealButton: some View {
        Button {
            revealNextClue()
        } label: {
            Label("Mostrar próxima pista", systemImage: "plus.circle.fill")
        }
        .buttonStyle(SecondaryButtonStyle())
        .disabled(cluesShown >= currentClueCount)
        .accessibilityHint("Revela a próxima pista. Cada pista extra diminui os pontos deste lugar.")
    }

    @ViewBuilder private var feedbackView: some View {
        if !feedback.isEmpty {
            Text(feedback)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(DesignSystem.Palette.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(DesignSystem.Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    @ViewBuilder private var answerSection: some View {
        if difficulty.optionCount != nil {
            optionsSection
        } else {
            searchSection
        }
    }

    // MARK: Respostas com opções

    private var optionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(kind.question)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(options) { option in
                    optionButton(option)
                }
            }
            livePointsLabel
        }
        .dsCard()
    }

    private func optionButton(_ option: GeoPlace) -> some View {
        let tried = triedIDs.contains(option.id)
        return Button {
            guess(option)
        } label: {
            optionLabel(option, tried: tried)
        }
        .buttonStyle(AnswerButtonStyle())
        .disabled(tried)
        .accessibilityLabel(tried ? "\(option.name), já tentado" : option.name)
    }

    private func optionLabel(_ option: GeoPlace, tried: Bool) -> some View {
        VStack(spacing: 6) {
            if !option.flag.isEmpty {
                Text(option.flag)
                    .font(.title2)
                    .accessibilityHidden(true)
            }
            Text(option.name)
                .font(.footnote.weight(.bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(tried ? Color.secondary : DesignSystem.Palette.ink)
        }
        .frame(maxWidth: .infinity, minHeight: 78)
        .padding(.horizontal, 6)
        .background(DesignSystem.Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .opacity(tried ? 0.6 : 1)
    }

    // MARK: Respostas com busca (Difícil)

    private var searchSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(kind.question)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            searchField
            searchResults
            livePointsLabel
        }
        .dsCard()
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField("Buscar lugar", text: $searchText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .accessibilityLabel("Buscar lugar")
        }
        .padding(12)
        .background(DesignSystem.Palette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var searchResults: some View {
        let matches = filteredPlaces
        return VStack(alignment: .leading, spacing: 8) {
            if matches.isEmpty {
                Text("Nenhum lugar encontrado.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            ForEach(matches) { place in
                searchRow(place)
            }
        }
    }

    private var filteredPlaces: [GeoPlace] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let all = GeoCatalog.places(kind: kind)
        guard !query.isEmpty else { return all }
        return all.filter { $0.name.localizedStandardContains(query) }
    }

    private func searchRow(_ place: GeoPlace) -> some View {
        let tried = triedIDs.contains(place.id)
        return Button {
            guess(place)
        } label: {
            searchRowLabel(place, tried: tried)
        }
        .buttonStyle(AnswerButtonStyle())
        .disabled(tried)
        .accessibilityLabel(tried ? "\(place.name), já tentado" : place.name)
    }

    private func searchRowLabel(_ place: GeoPlace, tried: Bool) -> some View {
        HStack(spacing: 10) {
            if !place.flag.isEmpty {
                Text(place.flag)
                    .accessibilityHidden(true)
            }
            Text(place.name)
                .font(.body)
                .foregroundStyle(tried ? Color.secondary : DesignSystem.Palette.ink)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 8)
            if tried {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .padding(.horizontal, 12)
        .background(DesignSystem.Palette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var livePointsLabel: some View {
        Text("Acertar agora vale \(livePoints) pontos.")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.secondary)
    }

    // MARK: Lugar descoberto

    private func solvedCard(_ place: GeoPlace) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.seal.fill")
                .font(.largeTitle)
                .foregroundStyle(DesignSystem.Palette.accent)
                .accessibilityHidden(true)
            if !place.flag.isEmpty {
                Text(place.flag)
                    .font(.largeTitle)
                    .accessibilityHidden(true)
            }
            Text(place.name)
                .font(.system(.title2, design: .rounded, weight: .black))
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Text("+\(results.last?.points ?? 0) pontos")
                .font(.headline)
                .foregroundStyle(DesignSystem.Palette.amber)
            Button {
                nextRound()
            } label: {
                Label(isLastRound ? "Ver resultado" : "Próximo lugar", systemImage: "arrow.right.circle.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .frame(maxWidth: .infinity)
        .dsCard(padding: 20)
        .transition(reduceMotion ? AnyTransition.opacity : AnyTransition.scale(scale: 0.92).combined(with: .opacity))
    }

    // MARK: Resultado

    private var finished: some View {
        VStack(alignment: .leading, spacing: 18) {
            summaryCard
            roundList
            statTiles
            Button {
                startMatch()
            } label: {
                Label("Jogar de novo", systemImage: "arrow.clockwise")
            }
            .buttonStyle(PrimaryButtonStyle())
            Button("Mudar tipo ou dificuldade") {
                phase = .setup
            }
            .buttonStyle(SecondaryButtonStyle())
            Button("Sair") { dismiss() }
                .buttonStyle(SecondaryButtonStyle())
        }
    }

    private var summaryCard: some View {
        VStack(spacing: 8) {
            Text(newRecord ? "Novo recorde!" : "Partida concluída")
                .font(.caption.weight(.black))
                .foregroundStyle(DesignSystem.Palette.accent)
            Text("\(matchTotal)")
                .font(.system(.largeTitle, design: .rounded, weight: .black))
                .foregroundStyle(DesignSystem.Palette.amber)
                .contentTransition(.numericText())
            Text("pontos em \(results.count) lugares")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .dsCard(padding: 20)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Total: \(matchTotal) pontos em \(results.count) lugares")
    }

    private var roundList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Resumo")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ForEach(results) { result in
                roundRow(result)
            }
        }
        .dsCard()
    }

    private func roundRow(_ result: GeoRoundResult) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            if !result.place.flag.isEmpty {
                Text(result.place.flag)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(result.place.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(DesignSystem.Palette.ink)
                Text("Pistas usadas: \(result.cluesUsed) · Erros: \(result.misses)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text("\(result.points)")
                .font(.headline.monospacedDigit())
                .foregroundStyle(DesignSystem.Palette.amber)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(result.place.name): \(result.points) pontos, \(result.cluesUsed) pistas usadas, \(result.misses) erros")
    }

    // MARK: Ações

    private func startMatch() {
        let picked = GeoRules.deck(kind: kind, difficulty: difficulty)
        guard !picked.isEmpty else { return }
        deck = picked
        roundIndex = 0
        results = []
        newRecord = false
        phase = .playing
        prepareRound()
    }

    private func prepareRound() {
        cluesShown = 1
        misses = 0
        triedIDs = []
        solved = false
        feedback = ""
        searchText = ""
        if let place = currentPlace {
            options = GeoRules.options(for: place, difficulty: difficulty)
        } else {
            options = []
        }
    }

    private func revealNextClue() {
        guard !solved, let place = currentPlace, cluesShown < place.clues.count else { return }
        cluesShown += 1
        if let clue = place.clues.prefix(cluesShown).last {
            announce("Pista \(cluesShown): \(clue)")
        }
    }

    private func guess(_ option: GeoPlace) {
        guard !solved, let target = currentPlace else { return }
        if option.id == target.id {
            solveRound(target)
        } else {
            registerMiss(option)
        }
    }

    private func registerMiss(_ option: GeoPlace) {
        triedIDs.insert(option.id)
        misses += 1
        missCount += 1
        streak = 0
        let penalty = GeoRules.pointsPerMiss
        if cluesShown < currentClueCount {
            cluesShown += 1
            feedback = "\(option.name) não é o lugar. Você perdeu \(penalty) pontos, zerou a sequência e uma pista extra foi revelada."
        } else {
            feedback = "\(option.name) não é o lugar. Você perdeu \(penalty) pontos e zerou a sequência. Não há mais pistas."
        }
        announce(feedback)
    }

    private func solveRound(_ target: GeoPlace) {
        solved = true
        let points = GeoRules.points(cluesUsed: cluesShown, wrongGuesses: misses)
        if misses == 0 {
            streak += 1
        }
        results.append(GeoRoundResult(place: target, points: points, cluesUsed: cluesShown, misses: misses))
        successCount += 1
        announce("Isso mesmo: \(target.name). \(points) pontos.")
    }

    private func nextRound() {
        guard solved else { return }
        if isLastRound {
            finishMatch()
        } else {
            roundIndex += 1
            prepareRound()
        }
    }

    private func finishMatch() {
        let total = matchTotal
        newRecord = best > 0 && total > best
        if total > best {
            best = total
        }
        phase = .finished
        let message = newRecord
            ? "Partida encerrada com \(total) pontos. Novo recorde!"
            : "Partida encerrada com \(total) pontos."
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 600_000_000)
            announce(message)
        }
    }

    /// Anúncio para VoiceOver quando algo muda na partida.
    private func announce(_ text: String) {
        UIAccessibility.post(notification: .announcement, argument: text)
    }
}

// MARK: - Como jogar

private struct GeoRulesSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            DSDecorativeBackground {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Um lugar secreto é sorteado. As pistas aparecem uma de cada vez, do vago ao específico.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                        ruleCard("globe.americas.fill", "Objetivo", [
                            "Descubra o país ou a cidade secreta.",
                            "Cada partida tem \(GeoRules.roundsPerMatch) lugares."
                        ])
                        ruleCard("lightbulb.fill", "Pistas", [
                            "Começam vagas, como continente e clima, e ficam específicas, como bandeira e letra inicial.",
                            "Você pode mostrar a próxima pista quando quiser."
                        ])
                        ruleCard("list.bullet", "Respostas", [
                            "Fácil: 4 opções. Normal: 6 opções. Difícil: busque na lista de todos os lugares.",
                            "Um palpite errado custa \(GeoRules.pointsPerMiss) pontos, zera a sequência e revela a próxima pista."
                        ])
                        ruleCard("star.fill", "Pontuação", [
                            "Acertar com a primeira pista vale \(GeoRules.basePoints) pontos.",
                            "Cada pista extra tira \(GeoRules.pointsPerExtraClue) pontos. Cada lugar vale no mínimo \(GeoRules.minimumPoints) pontos."
                        ])
                        ruleCard("flame.fill", "Sequência e recorde", [
                            "Sequência: lugares acertados seguidos, sem nenhum palpite errado.",
                            "A melhor partida fica salva no aparelho."
                        ])
                    }
                    .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                    .padding(20)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Como jogar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fechar") { dismiss() }
                }
            }
        }
    }

    private func ruleCard(_ icon: String, _ title: String, _ lines: [String]) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(DesignSystem.Palette.accent)
                .frame(width: 30)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                ForEach(lines, id: \.self) { line in
                    Text(line)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .dsCard()
    }
}
