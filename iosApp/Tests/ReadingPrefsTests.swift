import XCTest
@testable import QuemSouEu

final class ReadingPrefsTests: XCTestCase {

    private func makeDefaults() throws -> (defaults: UserDefaults, suite: String) {
        let suite = "tests.readingprefs.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        return (defaults, suite)
    }

    // MARK: - Níveis de leitura

    func testPadraoNaoAlteraEspacamento() {
        XCTAssertEqual(ReadingPrefs.Level.standard.tracking, 0)
        XCTAssertEqual(ReadingPrefs.Level.standard.leading, 0)
    }

    func testEspacamentoCresceComOsNiveis() {
        let levels = ReadingPrefs.Level.allCases
        XCTAssertEqual(levels.map(\.tracking), levels.map(\.tracking).sorted())
        XCTAssertEqual(levels.map(\.leading), levels.map(\.leading).sorted())
        XCTAssertLessThan(ReadingPrefs.Level.standard.tracking, ReadingPrefs.Level.wide.tracking)
        XCTAssertLessThan(ReadingPrefs.Level.standard.leading, ReadingPrefs.Level.wide.leading)
    }

    func testValorDesconhecidoCaiNoPadrao() {
        XCTAssertEqual(ReadingPrefs.Level.from(9), .standard)
        XCTAssertEqual(ReadingPrefs.Level.from(-1), .standard)
    }

    func testValorGuardadoVoltaAoNivelCorreto() {
        XCTAssertEqual(ReadingPrefs.Level.from(ReadingPrefs.Level.wide.rawValue), .wide)
        XCTAssertEqual(ReadingPrefs.Level.from(ReadingPrefs.Level.medium.rawValue), .medium)
    }

    func testRotulosNaoVazios() {
        for level in ReadingPrefs.Level.allCases {
            XCTAssertFalse(level.label.isEmpty)
        }
    }

    // MARK: - Alto contraste

    func testAltoContrastoSegueOSistemaQuandoNuncaDefinido() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        XCTAssertTrue(DSContrastPrefs.isEnabled(defaults, systemPrefers: true))
        XCTAssertFalse(DSContrastPrefs.isEnabled(defaults, systemPrefers: false))
    }

    func testAltoContrastoExplicitoVenceOSistema() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        defaults.set(false, forKey: DSContrastPrefs.key)
        XCTAssertFalse(DSContrastPrefs.isEnabled(defaults, systemPrefers: true))

        defaults.set(true, forKey: DSContrastPrefs.key)
        XCTAssertTrue(DSContrastPrefs.isEnabled(defaults, systemPrefers: false))
    }

    func testChaveDeAltoContrasteEEstavel() {
        XCTAssertEqual(DSContrastPrefs.key, "settings.highContrast")
    }

    func testVariantesDeAltoContrasteSaoEscolhidasPelaFlag() {
        XCTAssertNotEqual(DS.Color.border(true), DS.Color.border(false))
        XCTAssertNotEqual(DS.Color.secondaryText(true), DS.Color.secondaryText(false))
        XCTAssertNotEqual(DS.Color.lime(true), DS.Color.lime(false))
        XCTAssertNotEqual(DS.Color.coral(true), DS.Color.coral(false))
        XCTAssertEqual(DS.Color.emphasized(DS.Color.accentLime, false), DS.Color.accentLime)
        XCTAssertEqual(DS.Color.emphasized(DS.Color.accentLime, true), DS.Color.accentLimeStrong)
    }
}
