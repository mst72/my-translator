import Foundation

@MainActor @Observable
final class AIService {
    private let debug = DebugLogService.shared

    var isTranslating = false
    var isGeneratingExercises = false
    var error: String?

    // MARK: - Factory

    private func makeClient(for provider: AIProvider) -> any AIClientProtocol {
        switch provider {
        case .anthropic:
            return AnthropicClient()
        default:
            return OpenAICompatibleClient(provider: provider)
        }
    }

    // MARK: - Public API

    func translate(
        text: String,
        sourceLanguage: String,
        targetLanguage: String,
        endpoint: String,
        apiKey: String,
        model: String,
        provider: AIProvider,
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
        let fallback = provider.capabilities.fallbackStructuredOutput?.rawValue ?? "none"
        debug.log(
            "Provider: \(provider.displayName), Model: \(model), Structured output: \(provider.capabilities.primaryStructuredOutput.rawValue) -> \(fallback)",
            level: .info
        )

        let responseText: String
        do {
            responseText = try await makeClient(for: provider).chatCompletion(
                endpoint: endpoint,
                apiKey: apiKey,
                model: model,
                messages: messages,
                temperature: Constants.AI.translationTemperature,
                maxTokens: Constants.AI.maxTranslationTokens,
                jsonMode: true,
                structuredOutput: .translationResponse
            )
        } catch {
            debug.log("API error: \(error.localizedDescription)", level: .error)
            throw error
        }

        debug.log("Raw response (\(responseText.count) chars):\n\(responseText.prefix(500))", level: .response)

        guard let data = responseText.data(using: .utf8) else {
            debug.log("Invalid UTF-8 in response", level: .error)
            throw AIClientError.decodingError("Invalid UTF-8 response")
        }

        do {
            var result = try JSONDecoder().decode(TranslationResponse.self, from: data)
            debug.log("Parsed OK: translation=\"\(result.translation.prefix(60))\"", level: .info)

            if isAnalysisIncomplete(
                result: result,
                includeMorphology: includeMorphology,
                includeGrammar: includeGrammar
            ) {
                debug.log("Incomplete analysis detected; retrying once with stricter instruction", level: .info)
                if let retried = try await retryIncompleteTranslation(
                    text: text,
                    sourceLanguage: sourceLanguage,
                    targetLanguage: targetLanguage,
                    endpoint: endpoint,
                    apiKey: apiKey,
                    model: model,
                    provider: provider,
                    baseSystemPrompt: systemPrompt,
                    includeMorphology: includeMorphology,
                    includeGrammar: includeGrammar
                ) {
                    result = retried
                }
            }

            return result
        } catch {
            debug.log("JSON decode error: \(error)", level: .error)
            if let fallback = fallbackTranslationResponse(from: responseText) {
                debug.log("Using fallback parser: translation-only response recovered", level: .info)
                return fallback
            }
            throw AIClientError.decodingError("Parse error. Raw: \(String(responseText.prefix(500)))")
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
        model: String,
        provider: AIProvider
    ) -> AsyncThrowingStream<String, Error> {
        let systemPrompt = AIPrompts.discussionSystem(
            sourceText: sourceText,
            translation: translation,
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage
        )

        var allMessages = [ChatMessage(role: "system", content: systemPrompt)]
        allMessages.append(contentsOf: messages)

        debug.log("Discussion stream: \(messages.count) messages, provider: \(provider.displayName)", level: .request)

        return makeClient(for: provider).streamChatCompletion(
            endpoint: endpoint,
            apiKey: apiKey,
            model: model,
            messages: allMessages,
            temperature: Constants.AI.discussionTemperature,
            maxTokens: Constants.AI.maxDiscussionTokens
        )
    }

    func generateExercises(
        cards: [VocabularyCardContext],
        sourceLanguage: String,
        targetLanguage: String,
        endpoint: String,
        apiKey: String,
        model: String,
        provider: AIProvider
    ) async throws -> ExerciseSetResponse {
        isGeneratingExercises = true
        error = nil
        defer { isGeneratingExercises = false }

        let systemPrompt = AIPrompts.exerciseGeneration(
            cards: cards,
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage
        )

        let wordList = cards.map(\.targetWord).joined(separator: ", ")
        let messages = [
            ChatMessage(role: "system", content: systemPrompt),
            ChatMessage(role: "user", content: "Generate exercises for: \(wordList)")
        ]

        debug.log("Generating exercises for: \(wordList), provider: \(provider.displayName)", level: .request)

        let responseText = try await makeClient(for: provider).chatCompletion(
            endpoint: endpoint,
            apiKey: apiKey,
            model: model,
            messages: messages,
            temperature: Constants.AI.exerciseTemperature,
            maxTokens: Constants.AI.maxExerciseTokens,
            jsonMode: true,
            structuredOutput: .exerciseSetResponse
        )

        debug.log("Exercise response (\(responseText.count) chars):\n\(responseText.prefix(300))", level: .response)

        guard let data = responseText.data(using: .utf8) else {
            throw AIClientError.decodingError("Invalid UTF-8 response")
        }

        return try JSONDecoder().decode(ExerciseSetResponse.self, from: data)
    }

    private func fallbackTranslationResponse(from responseText: String) -> TranslationResponse? {
        guard let translation = extractJSONStringField(named: "translation", from: responseText),
              !translation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }

        return TranslationResponse(
            translation: translation,
            interlinear: nil,
            morphology: nil,
            grammar_rules: nil,
            target_morphology: nil,
            target_grammar_rules: nil
        )
    }

    private func extractJSONStringField(named field: String, from text: String) -> String? {
        let escapedField = NSRegularExpression.escapedPattern(for: field)
        let pattern = "\"\(escapedField)\"\\s*:\\s*\"((?:\\\\.|[^\"\\\\])*)\""

        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range),
              match.numberOfRanges > 1,
              let valueRange = Range(match.range(at: 1), in: text) else {
            return nil
        }

        let rawValue = String(text[valueRange])
        let wrapped = "\"\(rawValue)\""
        if let wrappedData = wrapped.data(using: .utf8),
           let decoded = try? JSONDecoder().decode(String.self, from: wrappedData) {
            return decoded
        }

        return rawValue
            .replacingOccurrences(of: "\\\"", with: "\"")
            .replacingOccurrences(of: "\\n", with: "\n")
            .replacingOccurrences(of: "\\t", with: "\t")
            .replacingOccurrences(of: "\\\\", with: "\\")
    }

    private func isAnalysisIncomplete(
        result: TranslationResponse,
        includeMorphology: Bool,
        includeGrammar: Bool
    ) -> Bool {
        if result.interlinear?.isEmpty != false { return true }
        if includeMorphology, result.morphology?.isEmpty != false { return true }
        if includeMorphology, result.target_morphology?.isEmpty != false { return true }
        if includeGrammar, result.grammar_rules == nil { return true }
        if includeGrammar, result.target_grammar_rules == nil { return true }
        return false
    }

    private func retryIncompleteTranslation(
        text: String,
        sourceLanguage: String,
        targetLanguage: String,
        endpoint: String,
        apiKey: String,
        model: String,
        provider: AIProvider,
        baseSystemPrompt: String,
        includeMorphology: Bool,
        includeGrammar: Bool
    ) async throws -> TranslationResponse? {
        let retryPrompt = baseSystemPrompt + """

        CRITICAL FORMAT REQUIREMENTS:
        - "interlinear" must be a non-empty array.
        - "morphology" must be a non-empty array.
        - Use concise token-level values in interlinear fields.
        - Do not include commentary inside interlinear.source or interlinear.translation.
        """

        let retryMessages = [
            ChatMessage(role: "system", content: retryPrompt),
            ChatMessage(role: "user", content: text)
        ]

        do {
            let retryResponseText = try await makeClient(for: provider).chatCompletion(
                endpoint: endpoint,
                apiKey: apiKey,
                model: model,
                messages: retryMessages,
                temperature: Constants.AI.translationTemperature,
                maxTokens: Constants.AI.maxTranslationTokens,
                jsonMode: true,
                structuredOutput: .translationResponse
            )

            guard let retryData = retryResponseText.data(using: .utf8) else { return nil }
            let retried = try JSONDecoder().decode(TranslationResponse.self, from: retryData)
            if isAnalysisIncomplete(
                result: retried,
                includeMorphology: includeMorphology,
                includeGrammar: includeGrammar
            ) {
                return nil
            }
            debug.log("Retry produced complete analysis", level: .info)
            return retried
        } catch {
            debug.log("Retry failed: \(error.localizedDescription)", level: .error)
            return nil
        }
    }
}
