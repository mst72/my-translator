import Foundation
import SwiftData

@Model
final class GrammarRule {
    var title: String
    var explanation: String
    var examples: String
    var relatedWords: String

    var translationRecord: TranslationRecord?

    init(
        title: String,
        explanation: String = "",
        examples: String = "",
        relatedWords: String = ""
    ) {
        self.title = title
        self.explanation = explanation
        self.examples = examples
        self.relatedWords = relatedWords
    }
}
