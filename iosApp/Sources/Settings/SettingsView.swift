import SwiftUI

/// Ajustes: IA no aparelho e tom do narrador, experiência (vibração e lembrete diário), dados e sobre.
/// Aberto pelo botão de engrenagem da Home.
struct SettingsView: View {
    let onClose: () -> Void

    @State private var aiEnabled = SubGameAIPrefs.aiEnabled
    @State private var tone = SubGameAIPrefs.tone

    @AppStorage(DSHaptics.key) private var haptics = true
    @AppStorage("settings.dailyReminder") private var dailyReminder = false
    @AppStorage("settings.reminderHour") private var reminderHour = 20
    @State private var reminderDenied = false

    private var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—" }
    private var build: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—" }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Usar IA no aparelho", isOn: $aiEnabled)
                        .accessibilityIdentifier("settings-ai")
                    Picker("Tom do narrador", selection: $tone) {
                        ForEach(NarratorTone.allCases, id: \.self) { option in
                            Text(option.label).tag(option)
                        }
                    }
                    .disabled(!aiEnabled)
                } header: {
                    Text("IA")
                } footer: {
                    Text("A narração é gerada no próprio aparelho, quando ele for compatível. Sem IA, o jogo usa frases prontas.")
                }

                Section {
                    Toggle("Vibração", isOn: $haptics)
                        .accessibilityIdentifier("settings-haptics")
                    Toggle("Lembrete diário", isOn: $dailyReminder)
                        .accessibilityIdentifier("settings-reminder")
                    if dailyReminder {
                        Picker("Horário do lembrete", selection: $reminderHour) {
                            ForEach(6...23, id: \.self) { hour in
                                Text(String(format: "%02ld:00", hour)).tag(hour)
                            }
                        }
                        .pickerStyle(.menu)
                    }
                } header: {
                    Text("Experiência")
                } footer: {
                    if reminderDenied {
                        Text("Permita as notificações em Ajustes do iPhone para receber o lembrete.")
                    }
                }

                Section {
                    LabeledContent("Relatos de resposta errada", value: "\(AnswerReportStore.shared.count)")
                    ShareLink(item: AnswerReportStore.shared.exportText()) {
                        Label("Exportar relatos", systemImage: "square.and.arrow.up")
                    }
                    .disabled(AnswerReportStore.shared.count == 0)
                } header: {
                    Text("Dados")
                } footer: {
                    Text("Os relatos ficam neste aparelho e só saem daqui se você exportar.")
                }

                Section("Sobre") {
                    LabeledContent("Versão", value: "\(version) (\(build))")
                }
            }
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fechar", action: onClose)
                        .accessibilityIdentifier("settings-close")
                }
            }
            .onChange(of: aiEnabled) { _, newValue in
                SubGameAIPrefs.aiEnabled = newValue
            }
            .onChange(of: tone) { _, newValue in
                SubGameAIPrefs.tone = newValue
            }
            .onChange(of: dailyReminder) { _, on in
                Task { await setReminder(on: on) }
            }
            .onChange(of: reminderHour) { _, hour in
                guard dailyReminder else { return }
                Task { await scheduleReminder(hour: hour) }
            }
        }
        .tint(DS.Color.brandPurple)
    }

    /// Liga ou desliga o lembrete. A permissão só é pedida aqui, ao ligar. Se for negada, o interruptor volta a desligado.
    private func setReminder(on: Bool) async {
        if on {
            await scheduleReminder(hour: reminderHour)
        } else {
            DailyReminder.cancel()
            reminderDenied = false
        }
    }

    private func scheduleReminder(hour: Int) async {
        let scheduled = await DailyReminder.schedule(hour: hour)
        reminderDenied = !scheduled
        if !scheduled {
            dailyReminder = false
        }
    }
}
