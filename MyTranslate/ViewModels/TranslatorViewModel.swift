import Foundation
import SwiftData

@MainActor @Observable
final class TranslatorViewModel {
    var sourceText = ""
    var translatedText = ""
    var sourceLanguageCode = "en"
    var targetLanguageCode = "ru"
    var isTranslating = false
    var error: String?
    var currentRecord: TranslationRecord?
    var selectedTab = 0 // 0=translation, 1=interlinear, 2=morphology, 3=grammar
    var detectedLanguageCode: String?
    var addedToVocabularyWord: String?

    private let aiService = AIService()
    private let languageService = LanguageService.shared

    var canTranslate: Bool {
        !sourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isTranslating
    }

    var detectedLanguageName: String? {
        guard let code = detectedLanguageCode,
              code != sourceLanguageCode else { return nil }
        return languageService.languageName(for: code)
    }

    func updateDetectedLanguage() {
        let text = sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.count >= 5 else {
            detectedLanguageCode = nil
            return
        }
        detectedLanguageCode = languageService.detectLanguage(text)
    }

    func applyDetectedLanguage() {
        guard let code = detectedLanguageCode else { return }
        sourceLanguageCode = code
        detectedLanguageCode = nil
    }

    func translate(settings: UserSettings, modelContext: ModelContext) async {
        guard canTranslate else { return }
        isTranslating = true
        error = nil

        let sourceName = languageService.languageName(for: sourceLanguageCode)
        let targetName = languageService.languageName(for: targetLanguageCode)
        let apiKey = KeychainService.shared.readOrLegacy(settings.apiKey)

        do {
            let response = try await aiService.translate(
                text: sourceText,
                sourceLanguage: sourceName,
                targetLanguage: targetName,
                endpoint: settings.endpoint,
                apiKey: apiKey,
                model: settings.model,
                provider: settings.aiProvider,
                includeMorphology: true,
                includeGrammar: true
            )

            translatedText = response.translation

            // Create TranslationRecord
            let record = TranslationRecord(
                sourceText: sourceText,
                translatedText: response.translation,
                sourceLanguage: sourceLanguageCode,
                targetLanguage: targetLanguageCode
            )

            // Store interlinear
            if let items = response.interlinear {
                record.interlinear = items.map {
                    InterlinearWord(
                        source: $0.source ?? "",
                        translation: $0.translation ?? "",
                        partOfSpeech: $0.part_of_speech
                    )
                }
            }

            modelContext.insert(record)

            // Store morphology
            if let items = response.morphology {
                for item in items {
                    let entry = MorphologyEntry(
                        word: item.word ?? "",
                        lemma: item.lemma ?? "",
                        partOfSpeech: item.part_of_speech ?? "",
                        morphFeatures: item.features?.stringValue ?? "",
                        translation: item.translation ?? "",
                        notes: item.notes ?? ""
                    )
                    entry.translationRecord = record
                    modelContext.insert(entry)
                }
            }

            // Store grammar rules
            if let items = response.grammar_rules {
                for item in items {
                    let rule = GrammarRule(
                        title: item.title ?? "",
                        explanation: item.explanation ?? "",
                        examples: item.examples?.stringValue ?? "",
                        relatedWords: item.related_words?.stringValue ?? ""
                    )
                    rule.translationRecord = record
                    modelContext.insert(rule)
                }
            }

            // Store target morphology
            if let items = response.target_morphology {
                for item in items {
                    let entry = MorphologyEntry(
                        word: item.word ?? "",
                        lemma: item.lemma ?? "",
                        partOfSpeech: item.part_of_speech ?? "",
                        morphFeatures: item.features?.stringValue ?? "",
                        translation: item.translation ?? "",
                        notes: item.notes ?? "",
                        isTargetLanguage: true
                    )
                    entry.translationRecord = record
                    modelContext.insert(entry)
                }
            }

            // Store target grammar rules
            if let items = response.target_grammar_rules {
                for item in items {
                    let rule = GrammarRule(
                        title: item.title ?? "",
                        explanation: item.explanation ?? "",
                        examples: item.examples?.stringValue ?? "",
                        relatedWords: item.related_words?.stringValue ?? "",
                        isTargetLanguage: true
                    )
                    rule.translationRecord = record
                    modelContext.insert(rule)
                }
            }

            try modelContext.save()
            currentRecord = record

        } catch {
            self.error = error.localizedDescription
        }

        isTranslating = false
    }

    func swapLanguages() {
        let temp = sourceLanguageCode
        sourceLanguageCode = targetLanguageCode
        targetLanguageCode = temp

        if !translatedText.isEmpty {
            let tempText = sourceText
            sourceText = translatedText
            translatedText = tempText
        }
    }

    func addToVocabulary(
        word: String,
        translation: String,
        context: String,
        partOfSpeech: String? = nil,
        modelContext: ModelContext
    ) {
        let card = VocabularyCard(
            word: word,
            translation: translation,
            context: context,
            sourceLanguage: sourceLanguageCode,
            targetLanguage: targetLanguageCode,
            partOfSpeech: partOfSpeech
        )
        card.translationRecord = currentRecord
        modelContext.insert(card)
        try? modelContext.save()

        addedToVocabularyWord = word
        Task {
            try? await Task.sleep(for: .seconds(2))
            if addedToVocabularyWord == word {
                addedToVocabularyWord = nil
            }
        }
    }
}
