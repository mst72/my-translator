import Foundation

struct TranslationResponse: Codable {
    let translation: String
    let interlinear: [InterlinearItem]?
    let morphology: [MorphologyItem]?
    let grammar_rules: [GrammarRuleItem]?

    struct InterlinearItem: Codable {
        let source: String
        let translation: String
        let part_of_speech: String?
    }

    struct MorphologyItem: Codable {
        let word: String
        let lemma: String
        let part_of_speech: String
        let features: String?
        let translation: String?
        let notes: String?
    }

    struct GrammarRuleItem: Codable {
        let title: String
        let explanation: String
        let examples: String?
        let related_words: String?
    }
}

struct ExerciseSetResponse: Codable {
    let exercises: [ExerciseItem]

    struct ExerciseItem: Codable {
        let type: String
        let prompt: String
        let correct_answer: String
        let options: [String]?
        let words: [String]?
    }
}
