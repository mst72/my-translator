import Foundation

enum DiacriticService {
    /// Special characters per BCP-47 language code.
    /// Returns empty array if language uses only ASCII.
    static func characters(for languageCode: String) -> [String] {
        switch languageCode {
        case "lt": return ["ą","č","ę","ė","į","š","ų","ū","ž",
                           "Ą","Č","Ę","Ė","Į","Š","Ų","Ū","Ž"]
        case "pl": return ["ą","ć","ę","ł","ń","ó","ś","ź","ż",
                           "Ą","Ć","Ę","Ł","Ń","Ó","Ś","Ź","Ż"]
        case "de": return ["ä","ö","ü","ß","Ä","Ö","Ü"]
        case "fr": return ["à","â","ä","é","è","ê","ë","î","ï","ô","ù","û","ü","ç","œ","æ",
                           "À","Â","Ä","É","È","Ê","Ë","Î","Ï","Ô","Ù","Û","Ü","Ç","Œ","Æ"]
        case "es": return ["á","é","í","ó","ú","ñ","ü",
                           "Á","É","Í","Ó","Ú","Ñ"]
        default:   return []
        }
    }

    /// Returns true if the answer is acceptable, ignoring diacritical marks.
    static func matches(_ input: String, expected: String) -> Bool {
        let normalize: (String) -> String = {
            $0.folding(options: .diacriticInsensitive, locale: .current)
              .lowercased()
              .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return normalize(input) == normalize(expected)
    }

    /// Returns true only for an exact (case-insensitive, whitespace-trimmed) match.
    static func exactMatches(_ input: String, expected: String) -> Bool {
        input.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            == expected.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
