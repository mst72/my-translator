import Foundation
import SwiftData

@MainActor @Observable
final class ExerciseViewModel {
    var exercises: [Exercise] = []
    var currentIndex = 0
    var isGenerating = false
    var isInSession = false
    var sessionComplete = false
    var error: String?

    private let aiService = AIService()

    var currentExercise: Exercise? {
        guard isInSession, currentIndex < exercises.count else { return nil }
        return exercises[currentIndex]
    }

    var progress: Double {
        guard !exercises.isEmpty else { return 0 }
        return Double(currentIndex) / Double(exercises.count)
    }

    func generateExercises(
        cards: [VocabularyCard],
        sourceLanguage: String,
        targetLanguage: String,
        settings: UserSettings,
        modelContext: ModelContext
    ) async {
        isGenerating = true
        error = nil
        let apiKey = KeychainService.shared.readOrLegacy(settings.apiKey)

        let contexts = cards.map { card in
            VocabularyCardContext(
                targetWord: card.translation,
                nativeWord: card.word,
                partOfSpeech: card.partOfSpeech,
                contextSentence: card.translationRecord?.translatedText ?? ""
            )
        }

        do {
            let response = try await aiService.generateExercises(
                cards: contexts,
                sourceLanguage: LanguageService.shared.languageName(for: sourceLanguage),
                targetLanguage: LanguageService.shared.languageName(for: targetLanguage),
                endpoint: settings.endpoint,
                apiKey: apiKey,
                model: settings.model,
                provider: settings.aiProvider
            )

            exercises = response.exercises.map { item in
                let ex = Exercise(
                    type: ExerciseType(rawValue: item.type) ?? .fillInBlank,
                    relatedWord: item.relatedWord ?? "",
                    sourceLanguage: sourceLanguage,
                    targetLanguage: targetLanguage,
                    prompt: item.prompt,
                    correctAnswer: item.correct_answer,
                    options: item.options,
                    words: item.words
                )
                modelContext.insert(ex)
                return ex
            }
            try? modelContext.save()

            currentIndex = 0
            isInSession = !exercises.isEmpty
            sessionComplete = false
        } catch {
            self.error = error.localizedDescription
        }

        isGenerating = false
    }

    func submitAnswer(_ answer: String, modelContext: ModelContext) {
        guard let exercise = currentExercise else { return }
        exercise.userAnswer = answer
        exercise.isCorrect = DiacriticService.matches(answer, expected: exercise.correctAnswer)
        exercise.completedAt = Date()
        try? modelContext.save()
    }

    func nextExercise() {
        currentIndex += 1
        if currentIndex >= exercises.count {
            sessionComplete = true
            isInSession = false
        }
    }

    var correctCount: Int {
        exercises.filter { $0.isCorrect == true }.count
    }

    var completedCount: Int {
        exercises.filter { $0.completedAt != nil }.count
    }
}
