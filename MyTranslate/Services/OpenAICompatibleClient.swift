import Foundation

enum AIClientError: LocalizedError {
    case noAPIKey
    case invalidURL
    case httpError(statusCode: Int, body: String)
    case decodingError(String)
    case networkError(Error)
    case noContent

    var errorDescription: String? {
        switch self {
        case .noAPIKey:
            return "API key is not configured. Please set it in Settings."
        case .invalidURL:
            return "Invalid API endpoint URL."
        case .httpError(let code, let body):
            return "HTTP \(code): \(body)"
        case .decodingError(let msg):
            return "Failed to decode response: \(msg)"
        case .networkError(let err):
            return "Network error: \(err.localizedDescription)"
        case .noContent:
            return "Empty response from AI."
        }
    }
}

// ChatMessage defined here, visible across the module.
struct ChatMessage: Codable, Sendable {
    let role: String
    let content: String
}

struct ChatCompletionRequest: Codable {
    let model: String
    let messages: [ChatMessage]
    let temperature: Double?
    let max_tokens: Int?
    let stream: Bool?
    let response_format: ResponseFormat?

    struct ResponseFormat: Codable {
        let type: String
        let json_schema: JSONSchema?

        struct JSONSchema: Codable {
            let name: String
            let strict: Bool
            let schema: JSONValue
        }

        static func jsonObject() -> ResponseFormat {
            ResponseFormat(type: "json_object", json_schema: nil)
        }

        static func jsonSchema(name: String, strict: Bool, schema: JSONValue) -> ResponseFormat {
            ResponseFormat(
                type: "json_schema",
                json_schema: .init(name: name, strict: strict, schema: schema)
            )
        }
    }
}

struct ChatCompletionResponse: Codable {
    let choices: [Choice]

    struct Choice: Codable {
        let message: MessageContent
        let finish_reason: String?
    }

    struct MessageContent: Codable {
        let role: String?
        let content: String?
        let refusal: JSONValue?
    }
}

actor OpenAICompatibleClient: AIClientProtocol {
    private let provider: AIProvider
    private let session: URLSession

    init(provider: AIProvider = .openAI) {
        self.provider = provider
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 120
        self.session = URLSession(configuration: config)
    }

    func chatCompletion(
        endpoint: String,
        apiKey: String,
        model: String,
        messages: [ChatMessage],
        temperature: Double = 0.3,
        maxTokens: Int = 4000,
        jsonMode: Bool = false,
        structuredOutput: StructuredOutputKind? = nil
    ) async throws -> String {
        guard !apiKey.isEmpty || provider == .ollama else { throw AIClientError.noAPIKey }

        let outputStrategies: [StructuredOutputStrategy] = jsonMode
            ? provider.capabilities.structuredOutputStrategies
            : [.promptOnly]
        var lastError: Error?

        for (index, strategy) in outputStrategies.enumerated() {
            do {
                return try await chatCompletionOnce(
                    endpoint: endpoint,
                    apiKey: apiKey,
                    model: model,
                    messages: messages,
                    temperature: temperature,
                    maxTokens: maxTokens,
                    jsonMode: jsonMode,
                    structuredOutput: structuredOutput,
                    strategy: strategy
                )
            } catch let error as AIClientError {
                lastError = error
                let hasNext = index < outputStrategies.count - 1
                if hasNext, shouldRetryWithFallbackStrategy(error: error) {
                    continue
                }
                throw error
            } catch {
                lastError = error
                throw error
            }
        }

        throw lastError ?? AIClientError.noContent
    }

    nonisolated func streamChatCompletion(
        endpoint: String,
        apiKey: String,
        model: String,
        messages: [ChatMessage],
        temperature: Double = 0.7,
        maxTokens: Int = 2000
    ) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    guard !apiKey.isEmpty || self.provider == .ollama else {
                        continuation.finish(throwing: AIClientError.noAPIKey)
                        return
                    }
                    let url = try self.buildURL(endpoint: endpoint, model: model)
                    var request = URLRequest(url: url)
                    request.httpMethod = "POST"
                    self.applyAuthHeader(&request, apiKey: apiKey)
                    request.setValue("application/json", forHTTPHeaderField: "Content-Type")

                    let body = ChatCompletionRequest(
                        model: model,
                        messages: messages,
                        temperature: temperature,
                        max_tokens: maxTokens,
                        stream: true,
                        response_format: nil
                    )
                    request.httpBody = try JSONEncoder().encode(body)

                    let (bytes, response) = try await self.session.bytes(for: request)

                    if let httpResponse = response as? HTTPURLResponse,
                       !(200...299).contains(httpResponse.statusCode) {
                        continuation.finish(throwing: AIClientError.httpError(
                            statusCode: httpResponse.statusCode,
                            body: "Stream error"
                        ))
                        return
                    }

                    for try await line in bytes.lines {
                        guard line.hasPrefix("data: ") else { continue }
                        let payload = String(line.dropFirst(6))
                        if payload == "[DONE]" { break }

                        guard let data = payload.data(using: .utf8) else { continue }
                        if let chunk = try? JSONDecoder().decode(StreamChunk.self, from: data),
                           let delta = chunk.choices.first?.delta.content {
                            continuation.yield(delta)
                        }
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: AIClientError.networkError(error))
                }
            }
        }
    }

    // MARK: - Private

    private func chatCompletionOnce(
        endpoint: String,
        apiKey: String,
        model: String,
        messages: [ChatMessage],
        temperature: Double,
        maxTokens: Int,
        jsonMode: Bool,
        structuredOutput: StructuredOutputKind?,
        strategy: StructuredOutputStrategy
    ) async throws -> String {
        let url = try buildURL(endpoint: endpoint, model: model)
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        applyAuthHeader(&request, apiKey: apiKey)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let strictInstruction = structuredOutput?.strictJSONInstruction
            ?? "IMPORTANT: Return only one complete valid JSON object. Do not include markdown fences or extra text."
        let body = ChatCompletionRequest(
            model: model,
            messages: jsonMode ? withStrictJSONInstruction(messages, instruction: strictInstruction) : messages,
            temperature: temperature,
            max_tokens: maxTokens,
            stream: false,
            response_format: makeResponseFormat(
                strategy: strategy,
                jsonMode: jsonMode,
                structuredOutput: structuredOutput
            )
        )
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await performRequest(request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIClientError.networkError(URLError(.badServerResponse))
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw AIClientError.httpError(statusCode: httpResponse.statusCode, body: body)
        }

        let completion = try JSONDecoder().decode(ChatCompletionResponse.self, from: data)
        guard let firstChoice = completion.choices.first else {
            throw AIClientError.noContent
        }
        if let refusal = firstChoice.message.refusal {
            switch refusal {
            case .string(let message):
                let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    throw AIClientError.decodingError("Model refusal: \(trimmed)")
                }
            default:
                throw AIClientError.decodingError("Model refused to produce structured output.")
            }
        }
        guard let content = firstChoice.message.content, !content.isEmpty else {
            throw AIClientError.noContent
        }
        if jsonMode, firstChoice.finish_reason == "content_filter" {
            throw AIClientError.decodingError("Model output was blocked by content filter.")
        }

        return cleanJSONWrapper(content)
    }

    private nonisolated func makeResponseFormat(
        strategy: StructuredOutputStrategy,
        jsonMode: Bool,
        structuredOutput: StructuredOutputKind?
    ) -> ChatCompletionRequest.ResponseFormat? {
        guard jsonMode else { return nil }

        switch strategy {
        case .jsonSchema:
            guard let structuredOutput else {
                return ChatCompletionRequest.ResponseFormat.jsonObject()
            }
            return ChatCompletionRequest.ResponseFormat.jsonSchema(
                name: structuredOutput.schemaName,
                strict: true,
                schema: structuredOutput.schema
            )
        case .jsonObject:
            return ChatCompletionRequest.ResponseFormat.jsonObject()
        case .promptOnly:
            return nil
        }
    }

    private nonisolated func buildURL(endpoint: String, model: String) throws -> URL {
        let urlString: String
        switch provider {
        case .dial:
            urlString = "\(endpoint)/openai/deployments/\(model)/chat/completions?api-version=\(Constants.AI.apiVersion)"
        case .openAI, .gemini, .ollama:
            urlString = "\(endpoint)/chat/completions"
        case .anthropic:
            // AnthropicClient handles this provider; this code path should not be reached.
            assertionFailure("OpenAICompatibleClient should not be used with .anthropic provider")
            urlString = "\(endpoint)/chat/completions"
        }
        guard let url = URL(string: urlString) else { throw AIClientError.invalidURL }
        return url
    }

    private nonisolated func applyAuthHeader(_ request: inout URLRequest, apiKey: String) {
        switch provider {
        case .dial:
            request.setValue(apiKey, forHTTPHeaderField: "api-key")
        case .openAI, .gemini:
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        case .anthropic:
            // AnthropicClient handles this provider; this code path should not be reached.
            assertionFailure("OpenAICompatibleClient should not be used with .anthropic provider")
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        case .ollama:
            if !apiKey.isEmpty {
                request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
            }
        }
    }

    private nonisolated func withStrictJSONInstruction(
        _ messages: [ChatMessage],
        instruction: String
    ) -> [ChatMessage] {
        if let index = messages.firstIndex(where: { $0.role == "system" }) {
            var updated = messages
            let existing = updated[index]
            updated[index] = ChatMessage(role: "system", content: "\(existing.content)\n\n\(instruction)")
            return updated
        }
        var updated = messages
        updated.insert(ChatMessage(role: "system", content: instruction), at: 0)
        return updated
    }

    private func performRequest(_ request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(for: request)
        } catch {
            throw AIClientError.networkError(error)
        }
    }

    private nonisolated func shouldRetryWithFallbackStrategy(error: AIClientError) -> Bool {
        guard case .httpError(let statusCode, let body) = error else { return false }
        guard statusCode == 400 || statusCode == 422 else { return false }

        let normalizedBody = body.lowercased()
        return normalizedBody.contains("response_format")
            || normalizedBody.contains("json_schema")
            || normalizedBody.contains("schema")
            || normalizedBody.contains("unsupported")
    }

    private nonisolated func cleanJSONWrapper(_ content: String) -> String {
        var cleaned = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```json") {
            cleaned = String(cleaned.dropFirst(7))
        } else if cleaned.hasPrefix("```") {
            cleaned = String(cleaned.dropFirst(3))
        }
        if cleaned.hasSuffix("```") {
            cleaned = String(cleaned.dropLast(3))
        }
        cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        if let object = extractFirstJSONObject(from: cleaned) {
            cleaned = object
        }
        return cleaned
    }

    private nonisolated func extractFirstJSONObject(from text: String) -> String? {
        guard let start = text.firstIndex(of: "{") else { return nil }

        var depth = 0
        var insideString = false
        var escaped = false
        var index = start

        while index < text.endIndex {
            let char = text[index]

            if insideString {
                if escaped {
                    escaped = false
                } else if char == "\\" {
                    escaped = true
                } else if char == "\"" {
                    insideString = false
                }
            } else {
                if char == "\"" {
                    insideString = true
                } else if char == "{" {
                    depth += 1
                } else if char == "}" {
                    depth -= 1
                    if depth == 0 {
                        return String(text[start...index])
                    }
                }
            }

            index = text.index(after: index)
        }

        return nil
    }
}

private struct StreamChunk: Codable {
    let choices: [StreamChoice]
    struct StreamChoice: Codable {
        let delta: Delta
    }
    struct Delta: Codable {
        let content: String?
    }
}
