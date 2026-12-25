import SwiftUI

private enum AppTab: String, CaseIterable, Identifiable {
    case home = "Início"
    case categories = "Jogar"
    case collection = "Coleção"
    case profile = "Perfil"

    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .home: "house.fill"
        case .categories: "sparkles"
        case .collection: "trophy.fill"
        case .profile: "person.fill"
        }
    }
    var identifier: String {
        switch self {
        case .home: "tab.home"
        case .categories: "tab.categories"
        case .collection: "tab.collection"
        case .profile: "tab.profile"
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var progress: ProgressStore
    @AppStorage("onboarding.done.v1") private var onboardingDone = false
    @State private var selectedTab = AppTab.home
    @State private var activeCategory: Category?
    @State private var showingOnboarding = false
    @State private var showingSpy = false
    @State private var showingGeo = false
    @State private var showingFlags = false
    @State private var showingHangman = false
    @State private var showingMovies = false
    @State private var showingBrands = false
    @State private var showingDailyHangman = false
    @State private var showingSettings = false
    @State private var showingProgress = false

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                switch selectedTab {
                case .home:
                    HomeView(
                        play: { selectedTab = .categories },
                        resume: progress.interruptedRound.map { summary in
                            { activeCategory = summary.category }
                        },
                        showCollection: { selectedTab = .collection },
                        spy: { showingSpy = true },
                        geo: { showingGeo = true },
                        flags: { showingFlags = true },
                        hangman: { showingHangman = true },
                        movies: { showingMovies = true },
                        brands: { showingBrands = true },
                        dailyHangman: { showingDailyHangman = true },
                        openSettings: { showingSettings = true },
                        openProgress: { showingProgress = true }
                    )
                case .categories:
                    CategoryView(
                        onSelect: { activeCategory = $0 },
                        onSpy: { showingSpy = true },
                        onGeo: { showingGeo = true },
                        onFlags: { showingFlags = true },
                        onHangman: { showingHangman = true },
                        onMovies: { showingMovies = true },
                        onBrands: { showingBrands = true }
                    )
                case .collection:
                    ProgressViewScreen()
                case .profile:
                    ProfileView(showOnboarding: { showingOnboarding = true })
                }
            }
            BottomNavigation(selected: $selectedTab)
        }
        .fullScreenCover(item: $activeCategory) { category in
            GameView(category: category, playAnotherCategory: {
                activeCategory = nil
                selectedTab = .categories
            })
        }
        .fullScreenCover(isPresented: $showingSpy) {
            SpyGameView()
        }
        .fullScreenCover(isPresented: $showingGeo) {
            GeoGameView()
        }
        .fullScreenCover(isPresented: $showingFlags) {
            FlagsGameView(onClose: { showingFlags = false })
        }
        .fullScreenCover(isPresented: $showingHangman) {
            HangmanGameView(daily: false, onClose: { showingHangman = false })
        }
        .fullScreenCover(isPresented: $showingMovies) {
            MoviesGameView(onClose: { showingMovies = false })
        }
        .fullScreenCover(isPresented: $showingBrands) {
            BrandsGameView(onClose: { showingBrands = false })
        }
        .fullScreenCover(isPresented: $showingDailyHangman) {
            HangmanGameView(daily: true, onClose: { showingDailyHangman = false })
        }
        .fullScreenCover(isPresented: $showingProgress) {
            ProgressCenterView(onClose: { showingProgress = false })
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(onClose: { showingSettings = false })
        }
        .fullScreenCover(isPresented: Binding(
            get: { !onboardingDone || showingOnboarding },
            set: { if !$0 { showingOnboarding = false } }
        )) {
            OnboardingFlowView {
                onboardingDone = true
                showingOnboarding = false
                selectedTab = .categories
            }
        }
    }
}

/// Seção "Modos de jogo" da Home: o modo clássico leva à aba Jogar; os demais abrem em tela cheia.
private struct HomeModesSection: View {
    let play: () -> Void
    let spy: () -> Void
    let geo: () -> Void
    let flags: () -> Void
    let hangman: () -> Void
    let movies: () -> Void
    let brands: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            ModeSectionHeader(title: "Modos de jogo")
            GameModeCard(kind: .classic, identifier: "home.classic", action: play)
                .modeEntrance(delay: 0.06)
            GameModeCard(kind: .spy, identifier: "home.spy", action: spy)
                .modeEntrance(delay: 0.12)
            GameModeCard(kind: .geo, identifier: "home.geo", action: geo)
                .modeEntrance(delay: 0.18)
            GameModeCard(kind: .flags, identifier: "home-card-flags", action: flags)
                .modeEntrance(delay: 0.24)
            GameModeCard(kind: .hangman, identifier: "home-card-hangman", action: hangman)
                .modeEntrance(delay: 0.30)
            GameModeCard(kind: .movies, identifier: "home-card-movies", action: movies)
                .modeEntrance(delay: 0.36)
            GameModeCard(kind: .brands, identifier: "home-card-brands", action: brands)
                .modeEntrance(delay: 0.42)
        }
    }
}

private struct BottomNavigation: View {
    @Binding var selected: AppTab

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    withAnimation(DS.Motion.fast) { selected = tab }
                } label: {
                    VStack(spacing: DS.Space.xs) {
                        Image(systemName: tab.symbol)
                            .dsSymbolStyle(.system(size: 19))
                        Text(tab.rawValue)
                            .font(.caption2.weight(.semibold))
                    }
                    .foregroundStyle(selected == tab ? DS.Color.brandPurple : DesignSystem.Palette.lightInkMuted)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background {
                        if selected == tab {
                            Capsule().fill(DS.Color.brandPurple.opacity(0.12)).padding(.horizontal, 5)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected == tab ? .isSelected : [])
                .accessibilityIdentifier(tab.identifier)
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .background(DS.Color.surfaceLight.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Divider().opacity(0.45) }
    }
}

struct HomeView: View {
    @EnvironmentObject private var progress: ProgressStore
    let play: () -> Void
    let resume: (() -> Void)?
    let showCollection: () -> Void
    let spy: () -> Void
    let geo: () -> Void
    let flags: () -> Void
    let hangman: () -> Void
    let movies: () -> Void
    let brands: () -> Void
    let dailyHangman: () -> Void
    let openSettings: () -> Void
    let openProgress: () -> Void

    var body: some View {
        NavigationStack {
            DSLightCanvas {
                ScrollView {
                    VStack(alignment: .leading, spacing: DS.Space.xl) {
                        HStack(alignment: .top, spacing: DS.Space.s) {
                            VStack(alignment: .leading, spacing: DS.Space.s) {
                                DSMicroLabel("Quem sou eu?", color: DS.Color.brandPurple)
                                Text("Sua próxima investigação começa aqui.")
                                    .font(.system(.title, design: .rounded, weight: .bold))
                                    .foregroundStyle(DesignSystem.Palette.lightInk)
                                    .accessibilityAddTraits(.isHeader)
                            }
                            Spacer(minLength: 0)
                            Button(action: openSettings) {
                                Image(systemName: "gearshape.fill")
                                    .dsSymbolStyle(.title3)
                                    .foregroundStyle(DS.Color.brandPurple)
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Ajustes")
                            .accessibilityIdentifier("home-settings")
                        }

                        Button(action: openProgress) {
                            HStack(spacing: DS.Space.s) {
                                DSStatChip(asset: .streakFlame, value: "\(progress.streak)", label: "sequência")
                                DSStatChip(asset: .achievementTrophy, value: "\(progress.wins)", label: "acertos")
                            }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Abrir progresso")
                        .accessibilityValue("\(progress.streak) sequência, \(progress.wins) acertos")
                        .accessibilityIdentifier("home-progress-chips")

                        VStack(spacing: DS.Space.s) {
                            DSMascotView(size: 238)
                            Text("Pense em alguém. Eu sigo as pistas!")
                                .font(.headline)
                                .multilineTextAlignment(.center)
                                .foregroundStyle(DesignSystem.Palette.lightInk)
                        }
                        .frame(maxWidth: .infinity)
                        .dsCard(dark: false, padding: 18)

                        Button(action: play) {
                            Label("Jogar agora", systemImage: "arrow.right")
                        }
                        .buttonStyle(DSPrimaryButtonStyle())
                        .accessibilityIdentifier("home.play")

                        DailyChallengeCard(action: dailyHangman)

                        HomeModesSection(play: play, spy: spy, geo: geo, flags: flags, hangman: hangman, movies: movies, brands: brands)

                        if let resume {
                            Button(action: resume) {
                                Label("Continuar investigação", systemImage: "arrow.clockwise")
                            }
                            .buttonStyle(DSGhostButtonStyle(dark: false))
                        }

                        Button(action: showCollection) {
                            HStack(spacing: 14) {
                                Image(DesignSystem.Asset.achievementTrophy.rawValue)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 54, height: 54)
                                    .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Sua coleção")
                                        .font(.headline)
                                        .foregroundStyle(DesignSystem.Palette.lightInk)
                                    Text("\(progress.discoveredPersonIDs.count) personalidades descobertas")
                                        .font(.subheadline.monospacedDigit())
                                        .foregroundStyle(DesignSystem.Palette.lightInkMuted)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .dsSymbolStyle(.subheadline)
                                    .foregroundStyle(DesignSystem.Palette.lightInkMuted)
                                    .accessibilityHidden(true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .dsCard(dark: false, padding: 16)
                        }
                        .buttonStyle(AnswerButtonStyle())

                        Button(action: openProgress) {
                            Label("Progresso", systemImage: "chart.bar.fill")
                        }
                        .buttonStyle(DSGhostButtonStyle(dark: false))
                        .accessibilityIdentifier("home-progress")
                    }
                    .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    // Folga final: ao rolar até o fim, o botão "Progresso" fica inteiro acima da barra de abas.
                    .padding(.bottom, DS.Space.xxl + DS.Space.l)
                    .frame(maxWidth: .infinity)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}
