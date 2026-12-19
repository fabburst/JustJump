import Foundation

/// Minimal FR / EN localization helper for JustJump.
/// Defaults to French ("fr"); switchable live in Settings > General.
enum L10n {
    static let defaultsKey = "appLanguage"

    static var current: String {
        UserDefaults.standard.string(forKey: defaultsKey) ?? "fr"
    }

    static var isEnglish: Bool {
        current.lowercased().hasPrefix("en")
    }

    static func tr(_ fr: String, _ en: String) -> String {
        isEnglish ? en : fr
    }
}
