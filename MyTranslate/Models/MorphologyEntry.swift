import Foundation
import SwiftData

@Model
final class MorphologyEntry {
    var word: String
    var lemma: String
    var partOfSpeech: String
    var morphFeatures: String
    var translation: String
    var notes: String

    var translationRecord: TranslationRecord?

    init(
        word: String,
        lemma: String = "",
        partOfSpeech: String = "",
        morphFeatures: String = "",
        translation: String = "",
        notes: String = ""
    ) {
        self.word = word
        self.lemma = lemma
        self.partOfSpeech = partOfSpeech
        self.morphFeatures = morphFeatures
        self.translation = translation
        self.notes = notes
    }
}
