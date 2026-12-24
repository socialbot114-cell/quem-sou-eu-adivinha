import XCTest
@testable import QuemSouEu

final class SubGameAITests: XCTestCase {
    private var savedDefaults: UserDefaults = .standard
    private var suiteName = ""
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "SubGameAITests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        savedDefaults = SubGameAIPrefs.defaults
        SubGameAIPrefs.defaults = defaults
    }

    override func tearDown() {
        SubGameAIPrefs.defaults = savedDefaults
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = ""
        super.tearDown()
    }

    // MARK: - NearMiss

    func testExatoIgnoraCaixaAcentoEEspacos() {
        XCTAssertEqual(NearMiss.check(guess: "Brasil", answer: "Brasil", aliases: []), .exact)
        XCTAssertEqual(NearMiss.check(guess: "BRASIL", answer: "Brasil", aliases: []), .exact)
        XCTAssertEqual(NearMiss.check(guess: "  brasil ", answer: "Brasil", aliases: []), .exact)
        XCTAssertEqual(NearMiss.check(guess: "Japao", answer: "Japão", aliases: []), .exact)
        XCTAssertEqual(NearMiss.check(guess: "sério", answer: "Serio", aliases: []), .exact)
    }

    func testUmaLetraAMenosEhQuaseComMotivoDeFaltaDeLetra() {
        XCTAssertEqual(
            NearMiss.check(guess: "Brasi", answer: "Brasil", aliases: []),
            .close(reason: "faltou uma letra")
        )
    }

    func testTrocaDeUmaLetraEhQuaseComDicaDeOrtografia() {
        XCTAssertEqual(
            NearMiss.check(guess: "Brasol", answer: "Brasil", aliases: []),
            .close(reason: "quase! confira a ortografia")
        )
    }

    func testAliasExatoEhExato() {
        XCTAssertEqual(
            NearMiss.check(guess: "Deutschland", answer: "Alemanha", aliases: ["Deutschland"]),
            .exact
        )
    }

    func testAliasComUmaLetraAMenosEhQuase() {
        XCTAssertEqual(
            NearMiss.check(guess: "Deutschlnd", answer: "Alemanha", aliases: ["Deutschland"]),
            .close(reason: "faltou uma letra")
        )
    }

    func testPalavraLongaAceitaDoisErros() {
        // "paodequeijo" tem 11 letras: dois erros ainda são quase.
        XCTAssertEqual(
            NearMiss.check(guess: "Pao dequjo", answer: "Pão de queijo", aliases: []),
            .close(reason: "quase! confira a ortografia")
        )
        XCTAssertEqual(
            NearMiss.check(guess: "Pao de quejo", answer: "Pão de queijo", aliases: []),
            .close(reason: "faltou uma letra")
        )
    }

    func testPalavraCurtaNaoAceitaDoisErros() {
        XCTAssertEqual(NearMiss.check(guess: "Brsal", answer: "Brasil", aliases: []), .far)
    }

    func testRespostaLongeEhFar() {
        XCTAssertEqual(NearMiss.check(guess: "Japão", answer: "Brasil", aliases: []), .far)
        XCTAssertEqual(NearMiss.check(guess: "Peru", answer: "Pera", aliases: []), .far)
    }

    func testPalpiteVazioEhFar() {
        XCTAssertEqual(NearMiss.check(guess: "   ", answer: "Brasil", aliases: []), .far)
    }

    func testLevenshteinConhecido() {
        XCTAssertEqual(NearMiss.levenshtein(Array("kitten"), Array("sitting")), 3)
        XCTAssertEqual(NearMiss.levenshtein([], Array("abc")), 3)
    }

    // MARK: - Fallbacks do narrador

    func testFallbacksTemPeloMenosQuatroFrasesPorTomEEvento() {
        for tone in NarratorTone.allCases {
            for event in SubGameNarrator.Event.allCases {
                let phrases = SubGameNarratorFallbacks.phrases(for: event, tone: tone)
                XCTAssertGreaterThanOrEqual(phrases.count, 4, "\(tone) \(event)")
                for phrase in phrases {
                    XCTAssertFalse(phrase.trimmingCharacters(in: .whitespaces).isEmpty, "\(tone) \(event)")
                }
            }
        }
    }

    func testFallbackEhDeterministicoPorSemente() {
        let first = SubGameNarratorFallbacks.phrase(for: .correct, tone: .playful, seed: 7)
        XCTAssertEqual(first, SubGameNarratorFallbacks.phrase(for: .correct, tone: .playful, seed: 7))
        XCTAssertTrue(SubGameNarratorFallbacks.phrases(for: .correct, tone: .playful).contains(first))
    }

    func testFallbackDaSementeDaVoltaNaLista() {
        let options = SubGameNarratorFallbacks.phrases(for: .wrong, tone: .serious)
        XCTAssertEqual(SubGameNarratorFallbacks.phrase(for: .wrong, tone: .serious, seed: 4), options[0])
        XCTAssertEqual(SubGameNarratorFallbacks.phrase(for: .wrong, tone: .serious, seed: -1), options[options.count - 1])
    }

    func testTonsTemFrasesDiferentes() {
        XCTAssertNotEqual(
            SubGameNarratorFallbacks.phrases(for: .start, tone: .calm),
            SubGameNarratorFallbacks.phrases(for: .start, tone: .playful)
        )
        XCTAssertNotEqual(
            SubGameNarratorFallbacks.phrases(for: .start, tone: .playful),
            SubGameNarratorFallbacks.phrases(for: .start, tone: .serious)
        )
    }

    // MARK: - Preferências

    func testPreferenciasPadraoSaoCalmoELigado() {
        XCTAssertEqual(SubGameAIPrefs.tone, .calm)
        XCTAssertTrue(SubGameAIPrefs.aiEnabled)
    }

    func testTomESalvoNaSuiteIsolada() {
        SubGameAIPrefs.tone = .serious
        XCTAssertEqual(defaults.string(forKey: "subgame.ai.tone"), "serious")
        XCTAssertEqual(SubGameAIPrefs.tone, .serious)
    }

    func testDesligarIASalvaNaSuiteIsolada() {
        SubGameAIPrefs.aiEnabled = false
        XCTAssertEqual(defaults.bool(forKey: "subgame.ai.enabled"), false)
        XCTAssertFalse(SubGameAIPrefs.aiEnabled)
    }

    func testTomInvalidoVoltaAoPadrao() {
        defaults.set("bravo", forKey: "subgame.ai.tone")
        XCTAssertEqual(SubGameAIPrefs.tone, .calm)
    }

    func testRotulosEmPortugues() {
        XCTAssertEqual(NarratorTone.calm.label, "Calmo")
        XCTAssertEqual(NarratorTone.playful.label, "Zoeiro")
        XCTAssertEqual(NarratorTone.serious.label, "Sério")
    }

    // MARK: - Com a IA desligada, todo texto cai no fallback

    func testNarradorComIADesligadaDevolveOFallback() async {
        SubGameAIPrefs.aiEnabled = false
        let line = await SubGameNarrator.line(kind: .flags, event: .correct, fallback: "Texto de reserva")
        XCTAssertEqual(line, "Texto de reserva")
        await SubGameNarrator.prefetch(kind: .flags, events: [.start, .win])
    }

    func testCuriosidadeComIADesligadaDevolveOFato() async {
        SubGameAIPrefs.aiEnabled = false
        let line = await SubGameCuriosity.line(kind: .brands, subject: "Nike", fact: "Fundada em 1964.")
        XCTAssertEqual(line, "Fundada em 1964.")
    }

    func testDicaComIADesligadaDevolveAOriginal() async {
        SubGameAIPrefs.aiEnabled = false
        let line = await SubGameHintTailor.line(kind: .brands, hint: "Logo com um traço.", wrongGuess: "Adidas")
        XCTAssertEqual(line, "Logo com um traço.")
    }

    // MARK: - Validação da saída da IA (função pura, roda sem modelo)

    func testSaidaComNumeroNovoEhRecusada() {
        XCTAssertNil(SubGameAIClient.validated("Surgiu em 1970.", sources: ["Fundada em 1964."]))
    }

    func testSaidaComNomeProprioNovoEhRecusada() {
        XCTAssertNil(SubGameAIClient.validated("Fundada em 1964 por Phil Knight.", sources: ["Fundada em 1964."]))
    }

    func testSaidaComNumeroEMaiusculaDaFonteEhAceita() {
        XCTAssertEqual(
            SubGameAIClient.validated("A marca surgiu em 1964.", sources: ["Fundada em 1964."]),
            "A marca surgiu em 1964."
        )
        XCTAssertEqual(
            SubGameAIClient.validated("Fundada em 1964 pela Nike.", sources: ["Nike", "Fundada em 1964."]),
            "Fundada em 1964 pela Nike."
        )
    }

    func testSaidaComDuasFrasesOuVaziaEhRecusada() {
        XCTAssertNil(SubGameAIClient.validated("Primeira. Segunda.", sources: []))
        XCTAssertNil(SubGameAIClient.validated("   ", sources: []))
        XCTAssertNil(SubGameAIClient.validated(nil, sources: []))
    }

    func testIntroducesNewFactIgnoraCaixaEAcento() {
        XCTAssertFalse(SubGameAIClient.introducesNewFact("ela é de Sao Paulo.", sources: ["Ela é de São Paulo"]))
        XCTAssertTrue(SubGameAIClient.introducesNewFact("ela é de Paris.", sources: ["Ela é de São Paulo"]))
    }
}
