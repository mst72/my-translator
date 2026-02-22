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
        jsonMode: Bool = false
    ) async throws -> String {
        guard !apiKey.isEmpty else { throw AIClientError.noAPIKey }

        let url = try buildURL(endpoint: endpoint)
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let (systemPrompt, userMessages) = extractSystem(from: messages)
        let effectiveSystemPrompt = jsonMode && !systemPrompt.isEmpty
            ? systemPrompt + "\n\nIMPORTANT: Your entire response must be valid JSON. Output only the JSON object, no other text."
            : systemPrompt
        let body = AnthropicRequest(
            model: model,
            max_tokens: maxTokens,
            temperature: temperature,
            system: effectiveSystemPrompt.isEmpty ? nil : effectiveSystemPrompt,
            messages: userMessages,
            stream: false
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
        guard let text = completion.content.first?.text, !text.isEmpty else {
            throw AIClientError.noContent
        }
        return cleanJSONWrapper(text)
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
                        stream: true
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

    private func performRequest(_ request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(for: request)
        } catch {
            throw AIClientError.networkError(error)
        }
    }

    private nonisolated func cleanJSONWrapper(_ content: String) -> String {
        var cleaned = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```json") { cleaned = String(cleaned.dropFirst(7)) }
        else if cleaned.hasPrefix("```") { cleaned = String(cleaned.dropFirst(3)) }
        if cleaned.hasSuffix("```") { cleaned = String(cleaned.dropLast(3)) }
        cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        if let start = cleaned.firstIndex(of: "{"), let end = cleaned.lastIndex(of: "}") {
            cleaned = String(cleaned[start...end])
        }
        return cleaned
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
}

private struct AnthropicResponse: Codable {
    let content: [ContentBlock]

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
