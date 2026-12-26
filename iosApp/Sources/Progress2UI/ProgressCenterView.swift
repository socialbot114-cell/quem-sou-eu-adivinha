import SwiftUI

/// Central de progresso: estatísticas, conquistas, mapa de bandeiras, missões e revisão dos erros.
/// Tudo vem de `ProgressHub.shared`; as bandeiras acertadas vêm de `FlagsMastery` e o banco de bandeiras de `FlagsCatalog`.
/// "Treinar erros" abre o treino (sem pontuação) do jogo com mais erros, com as palavras e bandeiras erradas no sorteio.
@MainActor
struct ProgressCenterView: View {
    /// Abas do seletor segmentado, na ordem da tela.
    enum PanelTab: String, CaseIterable, Identifiable {
        case stats, achievements, map, missions, review, ranking

        var id: String { rawValue }

        var title: String {
            switch self {
            case .stats: return "Estatísticas"
            case .achievements: return "Conquistas"
            case .map: return "Mapa"
            case .missions: return "Missões"
            case .review: return "Revisão"
            case .ranking: return "Recordes"
            }
        }
    }

    /// Continente do mapa: bandeiras agrupadas pelo campo `categoria`.
    private struct MapSection: Identifiable {
        let id: String
        let title: String
        let countries: [FlagsCountry]
    }

    let onClose: () -> Void

    @ObservedObject private var hub = ProgressHub.shared
    @State private var tab = PanelTab.stats
    @State private var flags: [FlagsCountry] = []
    @State private var mastered = Set<String>()
    /// Nome de cada item errado, por "kind:itemID". Lido dos bancos do jogo.
    @State private var itemNames: [String: String] = [:]
    @State private var showTraining = false
    @State private var trainingKind = SubGameKind.flags
    @State private var reviewIDs = Set<String>()

    init(onClose: @escaping () -> Void) {
        self.onClose = onClose
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DS.Color.bgImmersive.ignoresSafeArea()
                VStack(spacing: 0) {
                    tabBar

                    ScrollView {
                        panelContent
                            .frame(maxWidth: DesignSystem.Metric.contentMaxWidth, alignment: .leading)
                            .frame(maxWidth: .infinity)
                            .padding(DS.Space.l)
                    }
                }
            }
            .navigationTitle("Progresso")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DS.Color.bgImmersive, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fechar", action: onClose)
                        .accessibilityIdentifier("progress-close")
                }
            }
        }
        .onAppear {
            mastered = FlagsMastery.load()
            loadCatalogs()
        }
        .fullScreenCover(isPresented: $showTraining) {
            trainingCover
        }
    }

    /// Seletor de abas rolável na horizontal, sem indicador: os títulos completos cabem sem cortar.
    private var tabBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DS.Space.s) {
                ForEach(PanelTab.allCases) { panel in
                    tabButton(panel)
                }
            }
            .padding(.horizontal, DS.Space.l)
            .padding(.vertical, DS.Space.s)
        }
        // Altura do conteúdo, para a barra não disputar espaço com a área de painéis.
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityIdentifier("progress-tabs")
    }

    private func tabButton(_ panel: PanelTab) -> some View {
        let selected = tab == panel
        return Button {
            tab = panel
        } label: {
            Text(panel.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(selected ? DS.Color.textOnLime : DS.Color.textPrimaryDark)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, DS.Space.m)
                .frame(minHeight: 44)
                .background(selected ? DS.Color.accentLime : DS.Color.surfaceDark, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("progress-tab-\(panel.rawValue)")
    }

    @ViewBuilder private var panelContent: some View {
        switch tab {
        case .stats:
            statsPanel
        case .achievements:
            achievementsPanel
        case .map:
            mapPanel
        case .missions:
            missionsPanel
        case .review:
            reviewPanel
        case .ranking:
            LocalRankingView()
        }
    }

    // MARK: - Estatísticas

    private var statsPanel: some View {
        VStack(alignment: .leading, spacing: DS.Space.l) {
            levelCard
            streakCard
            weekCard
        }
    }

    private var levelCard: some View {
        let progress = unit(Double(hub.levelProgress))
        let percent = Int((progress * 100).rounded())
        let spoken = "Nível \(hub.level), \(hub.title), \(hub.xp) XP, progresso de \(percent) por cento"
        return VStack(alignment: .leading, spacing: DS.Space.m) {
            DSMicroLabel("Nível")
            Text("Nível \(hub.level)")
                .font(.title.weight(.bold))
                .foregroundStyle(DS.Color.textPrimaryDark)
            Text("\(hub.title)")
                .font(.headline)
                .foregroundStyle(DS.Color.accentLime)
            ProgressView(value: progress, total: 1)
                .tint(DS.Color.accentLime)
            Text("\(hub.xp) XP")
                .font(.caption.monospacedDigit())
                .foregroundStyle(DS.Color.textSecondaryDark)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    private var streakCard: some View {
        let graceText = hub.streak.graceAvailable ? "Folga disponível" : "Folga indisponível"
        let graceTint = hub.streak.graceAvailable ? DS.Color.accentLime : DS.Color.textSecondaryDark
        return VStack(alignment: .leading, spacing: DS.Space.m) {
            HStack(alignment: .center, spacing: DS.Space.s) {
                DSMicroLabel("Sequência")
                Spacer(minLength: DS.Space.s)
                DSChip(graceText, systemImage: "shield", tint: graceTint)
            }
            HStack(alignment: .firstTextBaseline, spacing: DS.Space.s) {
                Text("\(hub.streak.current)")
                    .font(.largeTitle.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(DS.Color.textPrimaryDark)
                Text(hub.streak.current == 1 ? "dia seguido" : "dias seguidos")
                    .font(.subheadline)
                    .foregroundStyle(DS.Color.textSecondaryDark)
            }
            Text(bestStreakText)
                .font(.subheadline)
                .foregroundStyle(DS.Color.textSecondaryDark)
            streakCalendar
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true)
    }

    /// "Melhor sequência: 1 dia" ou "Melhor sequência: N dias".
    private var bestStreakText: String {
        let best = hub.streak.best
        return best == 1 ? "Melhor sequência: 1 dia" : "Melhor sequência: \(best) dias"
    }

    /// Os últimos 28 dias, do mais antigo ao de hoje. Dia com sequência fica lime.
    private var streakCalendar: some View {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let days = (0..<28).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
        let active = hub.streak.days
        let columns = Array(repeating: GridItem(.flexible(), spacing: DS.Space.xs), count: 7)
        return VStack(alignment: .leading, spacing: DS.Space.s) {
            DSMicroLabel("Últimos 28 dias")
            LazyVGrid(columns: columns, spacing: DS.Space.xs) {
                ForEach(days, id: \.self) { day in
                    dayCell(
                        day,
                        lit: active.contains { calendar.isDate($0, inSameDayAs: day) },
                        isToday: calendar.isDate(day, inSameDayAs: today)
                    )
                }
            }
        }
    }

    private func dayCell(_ day: Date, lit: Bool, isToday: Bool) -> some View {
        let number = Calendar.current.component(.day, from: day)
        let dateText = day.progressDayMonthWideText
        let todayText = isToday ? ", hoje" : ""
        let stateText = lit ? "com sequência" : "sem sequência"
        let spoken = "\(dateText)\(todayText), \(stateText)"
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        return Text("\(number)")
            .font(.caption.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(lit ? DS.Color.textOnLime : DS.Color.textSecondaryDark)
            .frame(maxWidth: .infinity, minHeight: 32)
            .background(lit ? DS.Color.accentLime : DS.Color.surfaceDark, in: shape)
            .overlay {
                if isToday {
                    shape.strokeBorder(DS.Color.textPrimaryDark, lineWidth: 1)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spoken)
    }

    private func bestGameText(_ record: GameRecord?) -> String {
        guard let record = record else { return "—" }
        let name: String
        switch record.kind {
        case .flags: name = "Bandeiras"
        case .hangman: name = "Forca"
        case .movies: name = "Filmes"
        case .brands: name = "Marcas"
        }
        return "\(name) \(record.score)/\(record.maxScore)"
    }

    private var weekCard: some View {
        let summary = hub.weeklySummary
        let rate = Int((summary.rate * 100).rounded())
        let columns = [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)]
        return VStack(alignment: .leading, spacing: DS.Space.m) {
            DSMicroLabel("Resumo da semana")
            LazyVGrid(columns: columns, alignment: .leading, spacing: DS.Space.m) {
                statTile("\(summary.games)", "Jogos")
                statTile("\(summary.hits)", "Acertos")
                statTile("\(rate)%", "Taxa de acerto")
                statTile(bestGameText(summary.bestGame), "Melhor jogo")
                statTile("\(summary.activeDays)", "Dias ativos")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true)
    }

    private func statTile(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.xs) {
            Text(value)
                .font(.title3.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(DS.Color.textPrimaryDark)
            Text(label)
                .font(.caption)
                .foregroundStyle(DS.Color.textSecondaryDark)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Conquistas

    private var achievementsPanel: some View {
        let unlockedCount = hub.achievements.filter { $0.unlockedAt != nil }.count
        return VStack(alignment: .leading, spacing: DS.Space.l) {
            Text("\(unlockedCount) de \(hub.achievements.count) desbloqueadas")
                .font(.subheadline)
                .foregroundStyle(DS.Color.textSecondaryDark)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: DS.Space.m)], spacing: DS.Space.m) {
                ForEach(hub.achievements, id: \.id) { item in
                    achievementCard(item)
                }
            }
        }
    }

    /// Conquista bloqueada: cinza, com barra de progresso. Desbloqueada: cor, com a data.
    private func achievementCard(_ item: Achievement) -> some View {
        let unlocked = item.unlockedAt != nil
        let progress = unit(Double(item.progress))
        let percent = Int((progress * 100).rounded())
        let spoken: String
        if let date = item.unlockedAt {
            spoken = "\(item.title), desbloqueada em \(date.progressDateText). \(item.detail)"
        } else {
            spoken = "\(item.title), bloqueada, \(percent) por cento. \(item.detail)"
        }
        return VStack(alignment: .leading, spacing: DS.Space.s) {
            Image(systemName: item.symbol)
                .font(.title2.weight(.semibold))
                .foregroundStyle(unlocked ? DS.Color.accentLime : DS.Color.textSecondaryDark)
                .accessibilityHidden(true)
            Text(item.title)
                .font(.headline)
                .foregroundStyle(unlocked ? DS.Color.textPrimaryDark : DS.Color.textSecondaryDark)
                .fixedSize(horizontal: false, vertical: true)
            Text(item.detail)
                .font(.caption)
                .foregroundStyle(DS.Color.textSecondaryDark)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if let date = item.unlockedAt {
                Text("Desbloqueada em \(date.progressDateText)")
                    .font(.caption2)
                    .foregroundStyle(DS.Color.textSecondaryDark)
            } else {
                ProgressView(value: progress, total: 1)
                    .tint(DS.Color.textSecondaryDark)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
        .dsCard(dark: true, padding: DS.Space.l)
        .saturation(unlocked ? 1 : 0.4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    // MARK: - Mapa

    /// Mapa de progresso: bandeiras por continente. As acertadas aparecem coloridas; as outras, esmaecidas e sem nome.
    private var mapPanel: some View {
        VStack(alignment: .leading, spacing: DS.Space.l) {
            if flags.isEmpty {
                Text("Não foi possível carregar o mapa de bandeiras.")
                    .font(.headline)
                    .foregroundStyle(DS.Color.textPrimaryDark)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .dsCard(dark: true)
            } else {
                Text("\(masteredCount) de \(flags.count) bandeiras acertadas")
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(DS.Color.textPrimaryDark)
                ForEach(mapSections) { section in
                    mapSectionView(section)
                }
            }
        }
    }

    private var masteredCount: Int {
        flags.filter { mastered.contains($0.id) }.count
    }

    private var mapSections: [MapSection] {
        let order = ["africa", "america", "asia", "europa", "oceania"]
        let grouped = Dictionary(grouping: flags, by: { $0.categoria })
        let known = order.compactMap { makeSection($0, grouped) }
        let others = grouped.keys.filter { !order.contains($0) }.sorted().compactMap { makeSection($0, grouped) }
        return known + others
    }

    private func makeSection(_ key: String, _ grouped: [String: [FlagsCountry]]) -> MapSection? {
        guard let list = grouped[key], let first = list.first else {
            return nil
        }
        return MapSection(id: key, title: first.extras.categoriaOriginal, countries: list)
    }

    private func mapSectionView(_ section: MapSection) -> some View {
        let done = section.countries.filter { mastered.contains($0.id) }.count
        return VStack(alignment: .leading, spacing: DS.Space.s) {
            HStack {
                DSMicroLabel(section.title)
                Spacer(minLength: DS.Space.s)
                Text("\(done) de \(section.countries.count)")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(DS.Color.textSecondaryDark)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: DS.Space.xs)], spacing: DS.Space.xs) {
                ForEach(section.countries) { country in
                    flagCell(country)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true, padding: DS.Space.l)
    }

    private func flagCell(_ country: FlagsCountry) -> some View {
        let isMastered = mastered.contains(country.id)
        let emoji = FlagsEngine.flagEmoji(iso: country.extras.iso) ?? "?"
        let spoken = isMastered ? country.nome : "Bandeira não acertada"
        return Text(emoji)
            .font(.system(size: 28))
            .frame(width: 44, height: 44)
            .grayscale(isMastered ? 0 : 1)
            .opacity(isMastered ? 1 : 0.25)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spoken)
    }

    // MARK: - Missões

    /// Três missões com barra. Campos usados: `title`, `detail` e `progress` (0 a 1).
    private var missionsPanel: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            ForEach(hub.missions.indices, id: \.self) { position in
                missionCard(hub.missions[position])
            }
        }
    }

    private func missionCard(_ mission: Mission) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            Text(mission.title)
                .font(.headline)
                .foregroundStyle(DS.Color.textPrimaryDark)
                .fixedSize(horizontal: false, vertical: true)
            Text(mission.isCompleted ? "Concluída" : "\(mission.current) de \(mission.target)")
                .font(.subheadline)
                .foregroundStyle(DS.Color.textSecondaryDark)
                .fixedSize(horizontal: false, vertical: true)
            ProgressView(value: unit(Double(mission.progress)), total: 1)
                .tint(DS.Color.accentLime)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true, padding: DS.Space.l)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Revisão

    private var reviewPanel: some View {
        let entries = hub.mistakes.sorted { $0.date > $1.date }
        let trainable = trainableKind(entries)
        return VStack(alignment: .leading, spacing: DS.Space.l) {
            if entries.isEmpty {
                emptyReview
            } else {
                VStack(alignment: .leading, spacing: DS.Space.s) {
                    DSMicroLabel("Erros recentes")
                    ForEach(entries.indices, id: \.self) { position in
                        mistakeRow(entries[position])
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .dsCard(dark: true)
            }
            if let kind = trainable {
                Button("Treinar erros de \(gameTitle(kind))") {
                    startTraining(kind, entries)
                }
                .buttonStyle(DSPrimaryButtonStyle())
                .accessibilityIdentifier("progress-train")
            }
        }
    }

    private var emptyReview: some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            Text("Nenhum erro registrado ainda.")
                .font(.headline)
                .foregroundStyle(DS.Color.textPrimaryDark)
            Text("Os erros de bandeiras e de forca aparecem aqui para você treinar.")
                .font(.subheadline)
                .foregroundStyle(DS.Color.textSecondaryDark)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true)
    }

    private func mistakeRow(_ entry: MistakeEntry) -> some View {
        let name = itemNames["\(entry.kind.rawValue):\(entry.itemID)"] ?? "Item indisponível"
        let dateText = entry.date.progressDayMonthText
        return HStack(alignment: .firstTextBaseline, spacing: DS.Space.m) {
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                Text(gameTitle(entry.kind))
                    .font(.caption)
                    .foregroundStyle(DS.Color.textSecondaryDark)
                Text(name)
                    .font(.body)
                    .foregroundStyle(DS.Color.textPrimaryDark)
            }
            Spacer(minLength: DS.Space.s)
            Text(dateText)
                .font(.caption.monospacedDigit())
                .foregroundStyle(DS.Color.textSecondaryDark)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// Jogo treinável com mais erros. Empate favorece as bandeiras. Nil sem erros em jogos treináveis.
    private func trainableKind(_ entries: [MistakeEntry]) -> SubGameKind? {
        let flagsCount = entries.filter { $0.kind == .flags }.count
        let hangmanCount = entries.filter { $0.kind == .hangman }.count
        if flagsCount == 0 && hangmanCount == 0 {
            return nil
        }
        return flagsCount >= hangmanCount ? .flags : .hangman
    }

    private func startTraining(_ kind: SubGameKind, _ entries: [MistakeEntry]) {
        reviewIDs = Set(entries.filter { $0.kind == kind }.map { $0.itemID })
        trainingKind = kind
        showTraining = true
    }

    /// Treino aberto a partir da revisão: sem pontuação e sem progresso.
    @ViewBuilder private var trainingCover: some View {
        switch trainingKind {
        case .flags:
            FlagsGameView(training: true, reviewIDs: reviewIDs, onClose: { showTraining = false })
        case .hangman:
            HangmanGameView(daily: false, training: true, reviewIDs: reviewIDs, onClose: { showTraining = false })
        default:
            EmptyView()
        }
    }

    private func gameTitle(_ kind: SubGameKind) -> String {
        switch kind {
        case .flags: return "Qual bandeira?"
        case .hangman: return "Forca"
        case .movies: return "Filmes"
        case .brands: return "Marcas"
        }
    }

    // MARK: - Dados

    /// Carrega as bandeiras e os nomes dos itens errados. Banco ausente ou inválido vira lista vazia.
    private func loadCatalogs() {
        flags = (try? FlagsCatalog.load(override: ContentPack.url(for: FlagsCatalog.fileName))) ?? []
        var names: [String: String] = [:]
        for country in flags {
            names["\(SubGameKind.flags.rawValue):\(country.id)"] = country.nome
        }
        let words = HangmanBank.load(override: ContentPack.url(for: HangmanBank.fileName))
        for word in words {
            names["\(SubGameKind.hangman.rawValue):\(word.id)"] = word.display
        }
        itemNames = names
    }

    private func unit(_ value: Double) -> Double {
        min(max(value, 0), 1)
    }
}

/// Datas do Progresso sempre em pt-BR, mesmo com o aparelho em outro idioma.
private extension Date {
    /// "25 de dez. de 2026"
    var progressDateText: String {
        formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(Locale(identifier: "pt_BR")))
    }

    /// "25 de dez." (sem ano)
    var progressDayMonthText: String {
        formatted(.dateTime.day().month(.abbreviated).locale(Locale(identifier: "pt_BR")))
    }

    /// "25 de dezembro" (sem ano)
    var progressDayMonthWideText: String {
        formatted(.dateTime.day().month(.wide).locale(Locale(identifier: "pt_BR")))
    }
}
