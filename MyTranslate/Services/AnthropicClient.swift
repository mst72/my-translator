import Foundation

actor AnthropicClient: AIClientProtocol {
    private let session: URLSession

    init() {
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
        guard !apiKey.isEmpty else { throw AIClientError.noAPIKey }

        let outputStrategies: [StructuredOutputStrategy] = jsonMode
            ? AIProvider.anthropic.capabilities.structuredOutputStrategies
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
                    guard !apiKey.isEmpty else {
                        continuation.finish(throwing: AIClientError.noAPIKey)
                        return
                    }
                    let url = try self.buildURL(endpoint: endpoint)
                    var request = URLRequest(url: url)
                    request.httpMethod = "POST"
                    request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
                    request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
                    request.setValue("application/json", forHTTPHeaderField: "Content-Type")

                    let (systemPrompt, userMessages) = self.extractSystem(from: messages)
                    let body = AnthropicRequest(
                        model: model,
                        max_tokens: maxTokens,
                        temperature: temperature,
                        system: systemPrompt.isEmpty ? nil : systemPrompt,
                        messages: userMessages,
                        stream: true,
                        output_format: nil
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
                        guard let data = payload.data(using: .utf8) else { continue }
                        if let event = try? JSONDecoder().decode(AnthropicStreamEvent.self, from: data),
                           event.type == "content_block_delta",
                           let text = event.delta?.text {
                            continuation.yield(text)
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
        let url = try buildURL(endpoint: endpoint)
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        applyStructuredOutputHeaders(&request, strategy: strategy, jsonMode: jsonMode)

        let (systemPrompt, userMessages) = extractSystem(from: messages)
        let strictInstruction = structuredOutput?.strictJSONInstruction
            ?? "IMPORTANT: Your entire response must be valid JSON. Output only one complete JSON object and no other text."
        let effectiveSystemPrompt = jsonMode
            ? withStrictJSONInstruction(systemPrompt, instruction: strictInstruction)
            : systemPrompt

        let body = AnthropicRequest(
            model: model,
            max_tokens: maxTokens,
            temperature: temperature,
            system: effectiveSystemPrompt.isEmpty ? nil : effectiveSystemPrompt,
            messages: userMessages,
            stream: false,
            output_format: makeOutputFormat(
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

        let completion = try JSONDecoder().decode(AnthropicResponse.self, from: data)
        if completion.stop_reason == "refusal" {
            throw AIClientError.decodingError("Model refused to produce structured output.")
        }
        guard let text = completion.content.first(where: { $0.type == "text" })?.text,
              !text.isEmpty else {
            throw AIClientError.noContent
        }
        return cleanJSONWrapper(text)
    }

    private nonisolated func buildURL(endpoint: String) throws -> URL {
        let urlString = "\(endpoint)/messages"
        guard let url = URL(string: urlString) else { throw AIClientError.invalidURL }
        return url
    }

    /// Extracts system message from messages array.
    /// Anthropic requires system as a top-level field, not a message in the array.
    private nonisolated func extractSystem(from messages: [ChatMessage]) -> (String, [ChatMessage]) {
        let system = messages.filter { $0.role == "system" }.map { $0.content }.joined(separator: "\n")
        let rest = messages.filter { $0.role != "system" }
        return (system, rest)
    }

    private nonisolated func withStrictJSONInstruction(_ systemPrompt: String, instruction: String) -> String {
        if systemPrompt.isEmpty {
            return instruction
        }
        return "\(systemPrompt)\n\n\(instruction)"
    }

    private nonisolated func makeOutputFormat(
        strategy: StructuredOutputStrategy,
        jsonMode: Bool,
        structuredOutput: StructuredOutputKind?
    ) -> AnthropicRequest.OutputFormat? {
        guard jsonMode else { return nil }

        switch strategy {
        case .jsonSchema:
            guard let structuredOutput else { return nil }
            return AnthropicRequest.OutputFormat(type: "json_schema", schema: structuredOutput.schema)
        case .jsonObject, .promptOnly:
            return nil
        }
    }

    private nonisolated func applyStructuredOutputHeaders(
        _ request: inout URLRequest,
        strategy: StructuredOutputStrategy,
        jsonMode: Bool
    ) {
        guard jsonMode,
              strategy == .jsonSchema,
              AIProvider.anthropic.capabilities.requiresStructuredOutputBetaHeader else { return }
        request.setValue("structured-outputs-2025-11-13", forHTTPHeaderField: "anthropic-beta")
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
        return normalizedBody.contains("output_format")
            || normalizedBody.contains("structured")
            || normalizedBody.contains("beta")
            || normalizedBody.contains("unsupported")
    }

    private nonisolated func cleanJSONWrapper(_ content: String) -> String {
        var cleaned = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```json") { cleaned = String(cleaned.dropFirst(7)) }
        else if cleaned.hasPrefix("```") { cleaned = String(cleaned.dropFirst(3)) }
        if cleaned.hasSuffix("```") { cleaned = String(cleaned.dropLast(3)) }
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

// MARK: - Codable models

private struct AnthropicRequest: Codable {
    let model: String
    let max_tokens: Int
    let temperature: Double
    let system: String?
    let messages: [ChatMessage]
    let stream: Bool
    let output_format: OutputFormat?

    struct OutputFormat: Codable {
        let type: String
        let schema: JSONValue?
    }
}

private struct AnthropicResponse: Codable {
    let content: [ContentBlock]
    let stop_reason: String?

    struct ContentBlock: Codable {
        let type: String
        let text: String?
    }
}

private struct AnthropicStreamEvent: Codable {
    let type: String
    let delta: Delta?

    struct Delta: Codable {
        let type: String?
        let text: String?
    }
}
