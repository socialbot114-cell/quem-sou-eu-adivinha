import Foundation

/// Textos localizáveis. Sem tabela `Localizable.strings` para o idioma, o `default` (PT-BR) é o que aparece.
///
/// Uso: `L10n.tr("home.title", default: "Quem Sou Eu?")`. As chaves sugeridas estão em
/// `iosApp/Resources/Localization/README_i18n.md`. Quando o en/es entrar, basta o `.strings` correspondente no bundle.
enum L10n {
    static func tr(_ key: String, default value: String) -> String {
        NSLocalizedString(key, tableName: nil, bundle: .main, value: value, comment: "")
    }
}
