import Foundation
import SwiftData

@MainActor @Observable
final class DiscussionViewModel {
    var messages: [DiscussionMessage] = []
    var inputText = ""
    var isStreaming = false
    var streamingContent = ""
    var error: String?

    private let aiService = AIService()

    func loadMessages(for record: TranslationRecord) {
        messages = (record.discussionMessages).sorted { $0.createdAt < $1.createdAt }
    }

    func sendMessage(
        record: TranslationRecord,
        settings: UserSettings,
        modelContext: ModelContext
    ) async {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isStreaming else { return }

        inputText = ""
        error = nil

        // Save user message
        let userMessage = DiscussionMessage(role: "user", content: text)
        userMessage.translationRecord = record
        modelContext.insert(userMessage)
        messages.append(userMessage)
        try? modelContext.save()

        // Prepare chat messages for AI
        let chatMessages = messages.map {
            ChatMessage(role: $0.role, content: $0.content)
        }

        // Start streaming
        isStreaming = true
        streamingContent = ""
        let apiKey = KeychainService.shared.readOrLegacy(settings.apiKey)

        let stream = aiService.discussionStream(
            messages: chatMessages,
            sourceText: record.sourceText,
            translation: record.translatedText,
            sourceLanguage: LanguageService.shared.languageName(for: record.sourceLanguage),
            targetLanguage: LanguageService.shared.languageName(for: record.targetLanguage),
            endpoint: settings.endpoint,
            apiKey: apiKey,
            model: settings.model,
            provider: settings.aiProvider
        )

        do {
            for try await chunk in stream {
                streamingContent += chunk
            }

            // Save assistant message
            let assistantMessage = DiscussionMessage(role: "assistant", content: streamingContent)
            assistantMessage.translationRecord = record
            modelContext.insert(assistantMessage)
            messages.append(assistantMessage)
            try? modelContext.save()
        } catch {
            self.error = error.localizedDescription
        }

        streamingContent = ""
        isStreaming = false
    }
}
