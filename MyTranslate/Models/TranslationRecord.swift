import Foundation
import SwiftData

@Model
final class TranslationRecord {
    var sourceText: String
    var translatedText: String
    var sourceLanguage: String
    var targetLanguage: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \MorphologyEntry.translationRecord)
    var morphologyEntries: [MorphologyEntry]

    @Relationship(deleteRule: .cascade, inverse: \GrammarRule.translationRecord)
    var grammarRules: [GrammarRule]

    @Relationship(deleteRule: .cascade, inverse: \DiscussionMessage.translationRecord)
    var discussionMessages: [DiscussionMessage]

    @Relationship(deleteRule: .cascade, inverse: \VocabularyCard.translationRecord)
    var vocabularyCards: [VocabularyCard]

    var interlinearJSON: Data?

    init(
        sourceText: String,
        translatedText: String,
        sourceLanguage: String,
        targetLanguage: String
    ) {
        self.sourceText = sourceText
        self.translatedText = translatedText
        self.sourceLanguage = sourceLanguage
        self.targetLanguage = targetLanguage
        self.createdAt = Date()
        self.morphologyEntries = []
        self.grammarRules = []
        self.discussionMessages = []
        self.vocabularyCards = []
    }

    var interlinear: [InterlinearWord]? {
        get {
            guard let data = interlinearJSON else { return nil }
            return try? JSONDecoder().decode([InterlinearWord].self, from: data)
        }
        set {
            interlinearJSON = try? JSONEncoder().encode(newValue)
        }
    }
}

struct InterlinearWord: Codable, Identifiable {
    var id: String { source }
    let source: String
    let translation: String
    let partOfSpeech: String?
}
