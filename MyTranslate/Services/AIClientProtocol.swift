import Foundation

/// Common interface for all AI provider clients.
/// Both implementations are actors (Sendable) so this protocol is safe to use
/// as `any AIClientProtocol` across actor boundaries.
protocol AIClientProtocol: Sendable {
    func chatCompletion(
        endpoint: String,
        apiKey: String,
        model: String,
        messages: [ChatMessage],
        temperature: Double,
        maxTokens: Int,
        jsonMode: Bool
    ) async throws -> String

    nonisolated func streamChatCompletion(
        endpoint: String,
        apiKey: String,
        model: String,
        messages: [ChatMessage],
        temperature: Double,
        maxTokens: Int
    ) -> AsyncThrowingStream<String, Error>
}
