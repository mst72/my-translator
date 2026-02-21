import Foundation

@MainActor @Observable
final class AIService {
    private let client = DIALClient()
    private let debug = DebugLogService.shared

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

        debug.log("Translating: \"\(text.prefix(80))\" (\(sourceLanguage) → \(targetLanguage))", level: .request)
        debug.log("Model: \(model), JSON mode: true, temp: \(Constants.AI.translationTemperature)", level: .info)

        let responseText: String
        do {
            responseText = try await client.chatCompletion(
                endpoint: endpoint,
                apiKey: apiKey,
                model: model,
                messages: messages,
                temperature: Constants.AI.translationTemperature,
                maxTokens: Constants.AI.maxTranslationTokens,
                jsonMode: true
            )
        } catch {
            debug.log("API error: \(error.localizedDescription)", level: .error)
            throw error
        }

        debug.log("Raw response (\(responseText.count) chars):\n\(responseText.prefix(500))", level: .response)

        guard let data = responseText.data(using: .utf8) else {
            debug.log("Invalid UTF-8 in response", level: .error)
            throw DIALError.decodingError("Invalid UTF-8 response")
        }

        do {
            let result = try JSONDecoder().decode(TranslationResponse.self, from: data)
            debug.log("Parsed OK: translation=\"\(result.translation.prefix(60))\", interlinear=\(result.interlinear?.count ?? 0), morphology=\(result.morphology?.count ?? 0), grammar=\(result.grammar_rules?.count ?? 0)", level: .info)
            return result
        } catch {
            debug.log("JSON decode error: \(error)", level: .error)
            throw DIALError.decodingError("Parse error. Raw: \(String(responseText.prefix(500)))")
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

        debug.log("Discussion stream: \(messages.count) messages", level: .request)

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

        debug.log("Generating exercises for: \(words.joined(separator: ", "))", level: .request)

        let responseText = try await client.chatCompletion(
            endpoint: endpoint,
            apiKey: apiKey,
            model: model,
            messages: messages,
            temperature: Constants.AI.exerciseTemperature,
            maxTokens: Constants.AI.maxExerciseTokens,
            jsonMode: true
        )

        debug.log("Exercise response (\(responseText.count) chars):\n\(responseText.prefix(300))", level: .response)

        guard let data = responseText.data(using: .utf8) else {
            throw DIALError.decodingError("Invalid UTF-8 response")
        }

        return try JSONDecoder().decode(ExerciseSetResponse.self, from: data)
    }
}
