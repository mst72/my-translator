import AVFoundation

@MainActor @Observable
final class TTSService {
    static let shared = TTSService()

    private let synthesizer = AVSpeechSynthesizer()
    var isSpeaking = false

    func speak(text: String, languageCode: String, rate: Float = 0.5) {
        stop()
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: bcp47Code(from: languageCode))
        utterance.rate = rate
        utterance.pitchMultiplier = 1.0
        isSpeaking = true
        synthesizer.speak(utterance)

        // Monitor completion
        Task { @MainActor in
            while synthesizer.isSpeaking {
                try? await Task.sleep(for: .milliseconds(200))
            }
            isSpeaking = false
        }
    }

    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        isSpeaking = false
    }

    private func bcp47Code(from code: String) -> String {
        // Map short codes to BCP 47 for AVSpeechSynthesisVoice
        let mapping: [String: String] = [
            "en": "en-US",
            "ru": "ru-RU",
            "lt": "lt-LT",
            "de": "de-DE",
            "fr": "fr-FR",
            "es": "es-ES",
            "it": "it-IT",
            "pt": "pt-BR",
            "zh": "zh-CN",
            "ja": "ja-JP",
            "ko": "ko-KR",
            "ar": "ar-SA",
            "tr": "tr-TR",
            "pl": "pl-PL",
            "uk": "uk-UA",
            "cs": "cs-CZ",
            "nl": "nl-NL",
            "sv": "sv-SE",
            "da": "da-DK",
            "fi": "fi-FI",
            "no": "nb-NO",
            "el": "el-GR",
            "he": "he-IL",
            "hi": "hi-IN",
            "th": "th-TH",
            "vi": "vi-VN",
            "ro": "ro-RO",
            "hu": "hu-HU",
            "bg": "bg-BG",
            "hr": "hr-HR",
            "sk": "sk-SK",
            "lv": "lv-LV",
            "et": "et-EE",
        ]
        return mapping[code] ?? code
    }
}
