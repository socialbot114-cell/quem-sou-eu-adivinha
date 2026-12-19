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
        GeoBackground {
            List {
                Section {
                    Text("As fotos vêm do Wikimedia Commons, sob licenças livres. Os arquivos foram redimensionados e recomprimidos para o app; o conteúdo da imagem não foi alterado.")
                        .font(.caption)
                        .foregroundStyle(GeoTheme.inkSoft)
                        .geoPaper(padding: 14)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        .listRowSeparator(.hidden)
                }
                Section {
                    ForEach(countries) { entry in
                        GeoPhotoCreditRow(entry: entry)
                    }
                } header: {
                    sectionTitle("Países")
                }
                Section {
                    ForEach(cities) { entry in
                        GeoPhotoCreditRow(entry: entry)
                    }
                } header: {
                    sectionTitle("Cidades")
                }
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("Fotos de lugares")
        .navigationBarTitleDisplayMode(.inline)
        .geoNavigationChrome()
    }

    /// Cabeçalho de seção sobre o mapa escuro, com o texto secundário de 84% de opacidade.
    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(GeoTheme.onNavySoft)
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

/// Cartão de crédito de uma foto, como uma ficha de arquivo sobre o mapa.
private struct GeoPhotoCreditRow: View {
    let entry: GeoPhotoEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(entry.placeName)
                .font(.system(.subheadline, design: .serif).weight(.bold))
                .foregroundStyle(GeoTheme.ink)
            Text("Autor: \(entry.author)")
                .font(.subheadline)
                .foregroundStyle(GeoTheme.ink)
            if let licenseURL = Self.url(entry.licenseUrl) {
                Link("Licença: \(entry.license)", destination: licenseURL)
                    .font(.caption.weight(.semibold))
            } else {
                Text("Licença: \(entry.license)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(GeoTheme.inkSoft)
            }
            if let commonsURL = Self.url(entry.commonsPage) {
                Link("Página da foto no Wikimedia Commons", destination: commonsURL)
                    .font(.caption.weight(.semibold))
            }
        }
        .tint(GeoTheme.blueInk)
        .geoPaper(padding: 16)
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
        .listRowSeparator(.hidden)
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
