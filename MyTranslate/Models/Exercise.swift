import Foundation
import SwiftData

enum ExerciseType: String, Codable, CaseIterable {
    case fillInBlank = "fill_in_blank"
    case chooseTranslation = "choose_translation"
    case composeSentence = "compose_sentence"
    case morphologyDrill = "morphology_drill"
}

@Model
final class Exercise {
    var type: String // ExerciseType rawValue
    var relatedWord: String
    var sourceLanguage: String
    var targetLanguage: String
    var prompt: String
    var correctAnswer: String
    var optionsJSON: Data? // [String] for multiple choice
    var wordsJSON: Data? // [String] for compose sentence
    var userAnswer: String?
    var isCorrect: Bool?
    var createdAt: Date
    var completedAt: Date?

    init(
        type: ExerciseType,
        relatedWord: String,
        sourceLanguage: String = "",
        targetLanguage: String = "",
        prompt: String,
        correctAnswer: String,
        options: [String]? = nil,
        words: [String]? = nil
    ) {
        self.type = type.rawValue
        self.relatedWord = relatedWord
        self.sourceLanguage = sourceLanguage
        self.targetLanguage = targetLanguage
        self.prompt = prompt
        self.correctAnswer = correctAnswer
        self.optionsJSON = options.flatMap { try? JSONEncoder().encode($0) }
        self.wordsJSON = words.flatMap { try? JSONEncoder().encode($0) }
        self.createdAt = Date()
    }

    var exerciseType: ExerciseType {
        ExerciseType(rawValue: type) ?? .fillInBlank
    }

    var options: [String] {
        guard let data = optionsJSON else { return [] }
        return (try? JSONDecoder().decode([String].self, from: data)) ?? []
    }

    var words: [String] {
        guard let data = wordsJSON else { return [] }
        return (try? JSONDecoder().decode([String].self, from: data)) ?? []
    }
}
