import Foundation

@MainActor @Observable
final class AIService {
    private let client = DIALClient()

    var isTranslating = false
    var isGeneratingExercises = false
    var error: String?

    func translate(
        text: String,
        sourceLanguage: String,
        targetLanguage: String,
        endpoint: String,
        apiKey: String,
        model: String,
        includeMorphology: Bool = true,
        includeGrammar: Bool = true
    ) async throws -> TranslationResponse {
        isTranslating = true
        error = nil
        defer { isTranslating = false }

        let systemPrompt = AIPrompts.translationSystem(
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage,
            includeMorphology: includeMorphology,
            includeGrammar: includeGrammar
        )

        let messages = [
            ChatMessage(role: "system", content: systemPrompt),
            ChatMessage(role: "user", content: text)
        ]

        let responseText = try await client.chatCompletion(
            endpoint: endpoint,
            apiKey: apiKey,
            model: model,
            messages: messages,
            temperature: Constants.AI.translationTemperature,
            maxTokens: Constants.AI.maxTranslationTokens,
            jsonMode: true
        )

        guard let data = responseText.data(using: .utf8) else {
            throw DIALError.decodingError("Invalid UTF-8 response")
        }

        do {
            return try JSONDecoder().decode(TranslationResponse.self, from: data)
        } catch {
            throw DIALError.decodingError("JSON parse failed: \(error.localizedDescription)")
        }
    }

    func discussionStream(
        messages: [ChatMessage],
        sourceText: String,
        translation: String,
        sourceLanguage: String,
        targetLanguage: String,
        endpoint: String,
        apiKey: String,
        model: String
    ) -> AsyncThrowingStream<String, Error> {
        let systemPrompt = AIPrompts.discussionSystem(
            sourceText: sourceText,
            translation: translation,
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage
        )

        var allMessages = [ChatMessage(role: "system", content: systemPrompt)]
        allMessages.append(contentsOf: messages)

        return client.streamChatCompletion(
            endpoint: endpoint,
            apiKey: apiKey,
            model: model,
            messages: allMessages,
            temperature: Constants.AI.discussionTemperature,
            maxTokens: Constants.AI.maxDiscussionTokens
        )
    }

    func generateExercises(
        words: [String],
        sourceLanguage: String,
        targetLanguage: String,
        endpoint: String,
        apiKey: String,
        model: String
    ) async throws -> ExerciseSetResponse {
        isGeneratingExercises = true
        error = nil
        defer { isGeneratingExercises = false }

        let systemPrompt = AIPrompts.exerciseGeneration(
            words: words,
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage
        )

        let messages = [
            ChatMessage(role: "system", content: systemPrompt),
            ChatMessage(role: "user", content: "Generate exercises for: \(words.joined(separator: ", "))")
        ]

        let responseText = try await client.chatCompletion(
            endpoint: endpoint,
            apiKey: apiKey,
            model: model,
            messages: messages,
            temperature: Constants.AI.exerciseTemperature,
            maxTokens: Constants.AI.maxExerciseTokens,
            jsonMode: true
        )

        guard let data = responseText.data(using: .utf8) else {
            throw DIALError.decodingError("Invalid UTF-8 response")
        }

        return try JSONDecoder().decode(ExerciseSetResponse.self, from: data)
    }
}
