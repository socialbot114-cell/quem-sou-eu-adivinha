import CryptoKit
import Foundation

/// Manifesto de um pacote de conteúdo: `ContentPacks/manifest.json`.
/// `schemaVersion` tem de ser 1. `version` é a versão do conteúdo, lida por `ContentPack.installedVersion`.
struct ContentPackManifest: Decodable, Equatable {
    struct Entry: Decodable, Equatable {
        /// Nome do arquivo, com `.json`. Ex.: `animais.json`.
        let name: String
        /// SHA-256 do arquivo em hexadecimal minúsculo.
        let sha256: String
    }

    let schemaVersion: Int
    let version: Int
    let files: [Entry]
}

enum ContentPackError: Error, Equatable {
    case missingManifest
    case invalidManifest
    case unsupportedSchema(Int)
    case unsafeFileName(String)
    case missingFile(String)
    case hashMismatch(String)
    case invalidContent(String)
    case noDestination
}

/// Pacotes de conteúdo baixados para `Documents/ContentPacks/`, usados no lugar do bundle quando válidos.
///
/// `url(for:)` só devolve um caminho se o manifesto lista o arquivo, o SHA-256 bate, `schemaVersion` é 1
/// no manifesto e no arquivo, e o JSON decodifica. Qualquer outra situação devolve nil e o app usa o bundle.
/// Tudo fica no aparelho: a instalação só recebe uma pasta que o usuário escolheu (com o security scope já aberto, se vier do Files).
enum ContentPack {
    static let folderName = "ContentPacks"
    static let manifestName = "manifest.json"
    static let expectedSchemaVersion = 1

    /// Caminho do pacote instalado para `name` (sem `.json`), ou nil para usar o bundle.
    /// `baseDirectory` substitui a pasta Documents; serve para testes com diretório temporário.
    static func url(for name: String, baseDirectory: URL? = nil) -> URL? {
        let fileName = "\(name).json"
        guard isSafeFileName(fileName), let root = packsRoot(baseDirectory) else { return nil }
        guard let manifest = loadInstalledManifest(in: root),
              let entry = manifest.files.first(where: { $0.name == fileName }) else {
            return nil
        }

        let fileURL = root.appendingPathComponent(fileName)
        guard
            let data = try? Data(contentsOf: fileURL),
            sha256Hex(data) == entry.sha256.lowercased(),
            hasExpectedSchema(data)
        else {
            return nil
        }
        return fileURL
    }

    /// Versão do manifesto instalado, ou nil se não há manifesto válido.
    static func installedVersion(baseDirectory: URL? = nil) -> Int? {
        guard let root = packsRoot(baseDirectory) else { return nil }
        return loadInstalledManifest(in: root)?.version
    }

    /// Instala a pasta `source`, que deve conter `manifest.json` e os arquivos listados nele.
    /// Valida tudo antes de mexer no destino. Se qualquer arquivo falhar, o pacote instalado não muda.
    static func install(from source: URL, baseDirectory: URL? = nil) throws {
        let manifestData = try readData(source.appendingPathComponent(manifestName), missing: .missingManifest)
        let manifest: ContentPackManifest
        do {
            manifest = try JSONDecoder().decode(ContentPackManifest.self, from: manifestData)
        } catch {
            throw ContentPackError.invalidManifest
        }
        guard manifest.schemaVersion == expectedSchemaVersion else {
            throw ContentPackError.unsupportedSchema(manifest.schemaVersion)
        }

        var payloads: [(name: String, data: Data)] = []
        for entry in manifest.files {
            guard isSafeFileName(entry.name) else {
                throw ContentPackError.unsafeFileName(entry.name)
            }
            let data = try readData(source.appendingPathComponent(entry.name), missing: .missingFile(entry.name))
            guard sha256Hex(data) == entry.sha256.lowercased() else {
                throw ContentPackError.hashMismatch(entry.name)
            }
            guard hasExpectedSchema(data) else {
                throw ContentPackError.invalidContent(entry.name)
            }
            payloads.append((name: entry.name, data: data))
        }

        guard let root = packsRoot(baseDirectory) else {
            throw ContentPackError.noDestination
        }
        let parent = root.deletingLastPathComponent()
        let fileManager = FileManager.default
        let staging = parent.appendingPathComponent("\(folderName)-staging-\(UUID().uuidString)", isDirectory: true)

        try fileManager.createDirectory(at: staging, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: staging) }

        for payload in payloads {
            try payload.data.write(to: staging.appendingPathComponent(payload.name), options: .atomic)
        }
        try manifestData.write(to: staging.appendingPathComponent(manifestName), options: .atomic)

        if fileManager.fileExists(atPath: root.path) {
            try fileManager.removeItem(at: root)
        }
        try fileManager.moveItem(at: staging, to: root)
    }

    // MARK: - Internos

    static func sha256Hex(_ data: Data) -> String {
        SHA256.hash(data: data)
            .map { byte -> String in
                let hex = String(byte, radix: 16)
                return byte < 16 ? "0" + hex : hex
            }
            .joined()
    }

    /// Só nomes simples `.json`: sem barra, sem `..`, sem ponto inicial.
    static func isSafeFileName(_ name: String) -> Bool {
        guard !name.isEmpty,
              name.hasSuffix(".json"),
              !name.hasPrefix("."),
              !name.contains("/"),
              !name.contains("..") else {
            return false
        }
        return name != manifestName
    }

    private struct SchemaHeader: Decodable {
        let schemaVersion: Int
    }

    /// Decodifica o JSON e confere `schemaVersion == 1`. Um JSON que não é objeto, ou sem o campo, falha.
    private static func hasExpectedSchema(_ data: Data) -> Bool {
        guard let header = try? JSONDecoder().decode(SchemaHeader.self, from: data) else {
            return false
        }
        return header.schemaVersion == expectedSchemaVersion
    }

    private static func loadInstalledManifest(in root: URL) -> ContentPackManifest? {
        guard
            let data = try? Data(contentsOf: root.appendingPathComponent(manifestName)),
            let manifest = try? JSONDecoder().decode(ContentPackManifest.self, from: data),
            manifest.schemaVersion == expectedSchemaVersion
        else {
            return nil
        }
        return manifest
    }

    private static func packsRoot(_ baseDirectory: URL?) -> URL? {
        let base = baseDirectory
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        return base?.appendingPathComponent(folderName, isDirectory: true)
    }

    private static func readData(_ url: URL, missing: ContentPackError) throws -> Data {
        do {
            return try Data(contentsOf: url)
        } catch {
            throw missing
        }
    }
}
