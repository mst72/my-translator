import Foundation

struct TranslationResponse: Codable {
    let translation: String
    let interlinear: [InterlinearItem]?
    let morphology: [MorphologyItem]?
    let grammar_rules: [GrammarRuleItem]?
    let target_morphology: [MorphologyItem]?
    let target_grammar_rules: [GrammarRuleItem]?

    struct InterlinearItem: Codable {
        let source: String?
        let translation: String?
        let part_of_speech: String?
    }

    struct MorphologyItem: Codable {
        let word: String?
        let lemma: String?
        let part_of_speech: String?
        let features: AnyCodableValue?
        let translation: String?
        let notes: String?
    }

    struct GrammarRuleItem: Codable {
        let title: String?
        let explanation: String?
        let examples: AnyCodableValue?
        let related_words: AnyCodableValue?
    }
}

/// Handles JSON values that could be String, [String], or other types
enum AnyCodableValue: Codable {
    case string(String)
    case array([String])
    case other

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let s = try? container.decode(String.self) {
            self = .string(s)
        } else if let arr = try? container.decode([String].self) {
            self = .array(arr)
        } else {
            self = .other
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let s): try container.encode(s)
        case .array(let a): try container.encode(a)
        case .other: try container.encodeNil()
        }
    }

    var stringValue: String {
        switch self {
        case .string(let s): return s
        case .array(let a): return a.joined(separator: "; ")
        case .other: return ""
        }
    }
}

struct ExerciseSetResponse: Codable {
    let exercises: [ExerciseItem]

    struct ExerciseItem: Codable {
        let type: String
        let prompt: String
        let correct_answer: String
        let relatedWord: String?
        let options: [String]?
        let words: [String]?
    }
}
