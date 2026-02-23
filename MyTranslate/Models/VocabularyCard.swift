import Foundation
import SwiftData

@Model
final class VocabularyCard {
    var word: String
    var translation: String
    var context: String
    var sourceLanguage: String
    var targetLanguage: String
    var partOfSpeech: String?
    var createdAt: Date

    // FSRS state stored as primitives for SwiftData compatibility
    var due: Date
    var stability: Double
    var difficulty: Double
    var reps: Int
    var lapses: Int
    var fsrsState: Int // 0=new, 1=learning, 2=review, 3=relearning

    var translationRecord: TranslationRecord?

    @Relationship(deleteRule: .cascade, inverse: \ReviewRecord.card)
    var reviewRecords: [ReviewRecord]

    init(
        word: String,
        translation: String,
        context: String = "",
        sourceLanguage: String = "",
        targetLanguage: String = "",
        partOfSpeech: String? = nil
    ) {
        self.word = word
        self.translation = translation
        self.context = context
        self.sourceLanguage = sourceLanguage
        self.targetLanguage = targetLanguage
        self.partOfSpeech = partOfSpeech
        self.createdAt = Date()
        self.due = Date()
        self.stability = 0
        self.difficulty = 0
        self.reps = 0
        self.lapses = 0
        self.fsrsState = 0
        self.reviewRecords = []
    }

    var isDue: Bool {
        due <= Date()
    }

    var stateDescription: String {
        switch fsrsState {
        case 0: return "New"
        case 1: return "Learning"
        case 2: return "Review"
        case 3: return "Relearning"
        default: return "Unknown"
        }
    }
}
