import UIKit

/// Uma foto do modo Onde Estou?: o lugar, o arquivo e os dados de crédito do Wikimedia Commons.
struct GeoPhotoEntry: Codable, Hashable, Identifiable {
    /// Id do lugar, igual a `GeoPlace.id` (ex.: "country-Brasil").
    let id: String
    /// Nome do arquivo dentro de GeoImages (ex.: "country-brasil.jpg").
    let file: String
    let title: String
    let commonsPage: String
    let author: String
    let license: String
    let licenseUrl: String
    let description: String

    /// Autor sem a origem ("Fulano from Cidade, País" vira "Fulano"). A legenda do caso usa este nome,
    /// porque a origem pode entregar o lugar. A tela de créditos mostra o autor completo.
    var authorForCase: String {
        author.components(separatedBy: " from ").first ?? author
    }
}

/// Fotos dos lugares. O manifest é lido uma vez, e cada imagem é decodificada na primeira vez que aparece.
enum GeoPhotoStore {
    /// Pasta de recursos com as fotos e o manifest.json (ver project.yml).
    private static let folder = "GeoImages"

    /// Todas as entradas do manifest, na ordem do arquivo.
    static let allEntries: [GeoPhotoEntry] = loadManifest()

    /// Entrada de cada lugar, por id.
    private static let entriesByPlace: [String: GeoPhotoEntry] = {
        var map: [String: GeoPhotoEntry] = [:]
        for entry in allEntries where map[entry.id] == nil {
            map[entry.id] = entry
        }
        return map
    }()

    private static let cache = NSCache<NSString, UIImage>()

    /// Entrada do lugar, ou nil se ele não tem foto.
    static func entry(for placeID: String) -> GeoPhotoEntry? {
        entriesByPlace[placeID]
    }

    /// Foto do lugar, ou nil se ela não estiver no pacote.
    static func image(for placeID: String) -> UIImage? {
        if let cached = cache.object(forKey: placeID as NSString) {
            return cached
        }
        guard let entry = entry(for: placeID),
              let url = fileURL(for: entry.file),
              let image = UIImage(contentsOfFile: url.path) else {
            return nil
        }
        cache.setObject(image, forKey: placeID as NSString)
        return image
    }

    private static func fileURL(for file: String) -> URL? {
        let name = (file as NSString).deletingPathExtension
        let ext = (file as NSString).pathExtension
        return Bundle.main.url(forResource: name, withExtension: ext, subdirectory: folder)
    }

    private static func loadManifest() -> [GeoPhotoEntry] {
        guard let url = Bundle.main.url(forResource: "manifest", withExtension: "json", subdirectory: folder),
              let data = try? Data(contentsOf: url),
              let entries = try? JSONDecoder().decode([GeoPhotoEntry].self, from: data) else {
            return []
        }
        return entries
    }
}
