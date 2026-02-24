import Foundation
import SwiftData

@Model
final class GrammarRule {
    var title: String
    var explanation: String
    var examples: String
    var relatedWords: String
    var isTargetLanguage: Bool = false

    var translationRecord: TranslationRecord?

    init(
        title: String,
        explanation: String = "",
        examples: String = "",
        relatedWords: String = "",
        isTargetLanguage: Bool = false
    ) {
        self.title = title
        self.explanation = explanation
        self.examples = examples
        self.relatedWords = relatedWords
        self.isTargetLanguage = isTargetLanguage
    }
}
