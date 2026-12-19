import SwiftUI

/// Créditos das fotos do modo Onde Estou?: lugar, autor, licença e links para a licença e para a página no Wikimedia Commons.
struct GeoPhotoCreditsView: View {
    private var countries: [GeoPhotoEntry] {
        entries(prefix: "country-")
    }

    private var cities: [GeoPhotoEntry] {
        entries(prefix: "city-")
    }

    var body: some View {
        List {
            Section {
                Text("As fotos vêm do Wikimedia Commons, sob licenças livres. Os arquivos foram redimensionados e recomprimidos para o app; o conteúdo da imagem não foi alterado.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Países") {
                ForEach(countries) { entry in
                    GeoPhotoCreditRow(entry: entry)
                }
            }
            Section("Cidades") {
                ForEach(cities) { entry in
                    GeoPhotoCreditRow(entry: entry)
                }
            }
        }
        .navigationTitle("Fotos de lugares")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func entries(prefix: String) -> [GeoPhotoEntry] {
        GeoPhotoStore.allEntries
            .filter { $0.id.hasPrefix(prefix) }
            .sorted { $0.placeName.localizedCompare($1.placeName) == .orderedAscending }
    }
}

private extension GeoPhotoEntry {
    /// Nome do lugar, sem o prefixo do tipo ("city-Nova York" vira "Nova York").
    var placeName: String {
        guard let dash = id.firstIndex(of: "-") else { return id }
        return String(id[id.index(after: dash)...])
    }
}

private struct GeoPhotoCreditRow: View {
    let entry: GeoPhotoEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(entry.placeName)
                .font(.headline)
            Text("Autor: \(entry.author)")
                .font(.subheadline)
            if let licenseURL = Self.url(entry.licenseUrl) {
                Link("Licença: \(entry.license)", destination: licenseURL)
                    .font(.caption.weight(.semibold))
            } else {
                Text("Licença: \(entry.license)")
                    .font(.caption.weight(.semibold))
            }
            if let commonsURL = Self.url(entry.commonsPage) {
                Link("Página da foto no Wikimedia Commons", destination: commonsURL)
                    .font(.caption.weight(.semibold))
            }
        }
        .padding(.vertical, 5)
    }

    /// Lê o link do manifest. Se houver caractere fora do ASCII, ele é codificado antes.
    private static func url(_ text: String) -> URL? {
        if let url = URL(string: text) {
            return url
        }
        guard let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            return nil
        }
        return URL(string: encoded)
    }
}
