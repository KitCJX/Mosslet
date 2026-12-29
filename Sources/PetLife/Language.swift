import Foundation
import Observation

public enum GameLanguage: String {
    case english = "en"
    case thai = "th"
}

/// The desktop can switch languages while running. CLI processes read the override once at launch.
@Observable public final class LanguageSettings {
    public static let shared = LanguageSettings()
    public var language: GameLanguage

    private init() {
        let code =
            ProcessInfo.processInfo.environment["MOSSLET_LANGUAGE"]
            ?? UserDefaults.standard.string(forKey: "MossletLanguage")
        language = code.flatMap(GameLanguage.init(rawValue:)) ?? .english
    }
}

public func gameText(_ english: @autoclosure () -> String, _ thai: @autoclosure () -> String) -> String {
    LanguageSettings.shared.language == .thai ? thai() : english()
}
