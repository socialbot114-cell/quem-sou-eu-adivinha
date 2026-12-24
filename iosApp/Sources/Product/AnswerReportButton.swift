import SwiftUI

/// Botão discreto "Resposta errada?" para os sub-jogos. Abre uma folha com nota opcional e salva no aparelho.
struct AnswerReportButton: View {
    let kind: SubGameKind
    let itemID: String

    @State private var isPresented = false
    @State private var note = ""
    @State private var isSaved = false

    init(kind: SubGameKind, itemID: String) {
        self.kind = kind
        self.itemID = itemID
    }

    var body: some View {
        Button {
            note = ""
            isSaved = false
            isPresented = true
        } label: {
            Text("Resposta errada?")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(DS.Color.textSecondaryDark)
                .underline()
                .frame(minHeight: 44)
                .padding(.horizontal, DS.Space.s)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("report-answer")
        .sheet(isPresented: $isPresented) {
            reportSheet
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .environment(\.colorScheme, .dark)
        }
    }

    @ViewBuilder
    private var reportSheet: some View {
        VStack(alignment: .leading, spacing: DS.Space.l) {
            if isSaved {
                Text("Obrigado, salvo no aparelho")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(DS.Color.textPrimaryDark)
                Text("Nada foi enviado. O relato fica guardado só neste aparelho.")
                    .font(.subheadline)
                    .foregroundStyle(DS.Color.textSecondaryDark)
                Spacer(minLength: 0)
                Button("Fechar") {
                    isPresented = false
                }
                .buttonStyle(DSPrimaryButtonStyle())
            } else {
                Text("Resposta errada?")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(DS.Color.textPrimaryDark)
                Text("Se quiser, conte o que está errado. O relato fica só neste aparelho.")
                    .font(.subheadline)
                    .foregroundStyle(DS.Color.textSecondaryDark)
                TextField("Opcional: qual seria a resposta certa?", text: $note, axis: .vertical)
                    .lineLimit(1...4)
                    .foregroundStyle(DS.Color.textPrimaryDark)
                    .padding(DS.Space.m)
                    .background(
                        DS.Color.surfaceDark,
                        in: RoundedRectangle(cornerRadius: DS.Radius.button, style: .continuous)
                    )
                Spacer(minLength: 0)
                Button("Salvar relato") {
                    save()
                }
                .buttonStyle(DSPrimaryButtonStyle())
                Button("Cancelar") {
                    isPresented = false
                }
                .buttonStyle(DSGhostButtonStyle())
            }
        }
        .padding(DS.Space.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(DS.Color.bgImmersive.ignoresSafeArea())
    }

    private func save() {
        AnswerReportStore.shared.add(kind: kind, itemID: itemID, note: note)
        isSaved = true
    }
}
