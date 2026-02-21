import Foundation
import NaturalLanguage

struct SupportedLanguage: Identifiable, Hashable {
    let code: String
    let name: String
    var id: String { code }
}

@MainActor @Observable
final class LanguageService {
    static let shared = LanguageService()

    let supportedLanguages: [SupportedLanguage] = [
        SupportedLanguage(code: "en", name: "English"),
        SupportedLanguage(code: "ru", name: "Russian"),
        SupportedLanguage(code: "lt", name: "Lithuanian"),
        SupportedLanguage(code: "de", name: "German"),
        SupportedLanguage(code: "fr", name: "French"),
        SupportedLanguage(code: "es", name: "Spanish"),
        SupportedLanguage(code: "it", name: "Italian"),
        SupportedLanguage(code: "pt", name: "Portuguese"),
        SupportedLanguage(code: "zh", name: "Chinese"),
        SupportedLanguage(code: "ja", name: "Japanese"),
        SupportedLanguage(code: "ko", name: "Korean"),
        SupportedLanguage(code: "ar", name: "Arabic"),
        SupportedLanguage(code: "tr", name: "Turkish"),
        SupportedLanguage(code: "pl", name: "Polish"),
        SupportedLanguage(code: "uk", name: "Ukrainian"),
        SupportedLanguage(code: "cs", name: "Czech"),
        SupportedLanguage(code: "nl", name: "Dutch"),
        SupportedLanguage(code: "sv", name: "Swedish"),
        SupportedLanguage(code: "da", name: "Danish"),
        SupportedLanguage(code: "fi", name: "Finnish"),
        SupportedLanguage(code: "no", name: "Norwegian"),
        SupportedLanguage(code: "el", name: "Greek"),
        SupportedLanguage(code: "he", name: "Hebrew"),
        SupportedLanguage(code: "hi", name: "Hindi"),
        SupportedLanguage(code: "th", name: "Thai"),
        SupportedLanguage(code: "vi", name: "Vietnamese"),
        SupportedLanguage(code: "ro", name: "Romanian"),
        SupportedLanguage(code: "hu", name: "Hungarian"),
        SupportedLanguage(code: "bg", name: "Bulgarian"),
        SupportedLanguage(code: "hr", name: "Croatian"),
        SupportedLanguage(code: "sk", name: "Slovak"),
        SupportedLanguage(code: "lv", name: "Latvian"),
        SupportedLanguage(code: "et", name: "Estonian"),
    ]

    func detectLanguage(_ text: String) -> String? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        guard let lang = recognizer.dominantLanguage else { return nil }
        return lang.rawValue
    }

    func languageName(for code: String) -> String {
        supportedLanguages.first(where: { $0.code == code })?.name ?? code
    }
}
