import Foundation
import SwiftData

@MainActor @Observable
final class SettingsViewModel {
    var apiKey = ""
    var endpoint = Constants.AI.defaultEndpoint
    var model = Constants.AI.defaultModel
    var provider: AIProvider = .openAI
    var sourceLanguageCode = "en"
    var targetLanguageCode = "ru"
    var ttsEnabled = true
    var ttsRate: Float = 0.5
    var isTesting = false
    var testResult: String?

    func loadSettings(modelContext: ModelContext) {
        let descriptor = FetchDescriptor<UserSettings>()
        if let settings = try? modelContext.fetch(descriptor).first {
            if KeychainService.shared.migrateLegacyAPIKeyIfNeeded(settings.apiKey) {
                settings.apiKey = ""
                try? modelContext.save()
            }

            apiKey = KeychainService.shared.readOrLegacy(settings.apiKey)
            endpoint = settings.endpoint
            model = settings.model
            provider = settings.aiProvider
            sourceLanguageCode = settings.sourceLanguageCode
            targetLanguageCode = settings.targetLanguageCode
            ttsEnabled = settings.ttsEnabled
            ttsRate = settings.ttsRate
        } else {
            apiKey = KeychainService.shared.readAPIKey()
        }
    }

    func saveSettings(modelContext: ModelContext) {
        let descriptor = FetchDescriptor<UserSettings>()
        let settings: UserSettings

        if let existing = try? modelContext.fetch(descriptor).first {
            settings = existing
        } else {
            settings = UserSettings()
            modelContext.insert(settings)
        }

        KeychainService.shared.saveAPIKey(apiKey)
        settings.apiKey = ""
        settings.endpoint = endpoint
        settings.model = model
        settings.provider = provider.rawValue
        settings.sourceLanguageCode = sourceLanguageCode
        settings.targetLanguageCode = targetLanguageCode
        settings.ttsEnabled = ttsEnabled
        settings.ttsRate = ttsRate
        try? modelContext.save()
    }

    func saveLanguageDefaults(
        sourceLanguageCode: String,
        targetLanguageCode: String,
        modelContext: ModelContext
    ) {
        self.sourceLanguageCode = sourceLanguageCode
        self.targetLanguageCode = targetLanguageCode

        let settings = getSettings(modelContext: modelContext)
        settings.sourceLanguageCode = sourceLanguageCode
        settings.targetLanguageCode = targetLanguageCode
        try? modelContext.save()
    }

    /// Called when user picks a different provider — auto-fills endpoint and model defaults.
    func applyProviderDefaults() {
        endpoint = provider.defaultEndpoint
        model = provider.defaultModel
    }

    func testConnection() async {
        isTesting = true
        testResult = nil

        let client: any AIClientProtocol
        switch provider {
        case .anthropic:
            client = AnthropicClient()
        default:
            client = OpenAICompatibleClient(provider: provider)
        }

        let messages = [
            ChatMessage(role: "user", content: "Say 'Connection successful' in exactly those words.")
        ]

        do {
            let result = try await client.chatCompletion(
                endpoint: endpoint,
                apiKey: apiKey,
                model: model,
                messages: messages,
                temperature: 0,
                maxTokens: 50,
                jsonMode: false,
                structuredOutput: nil
            )
            testResult = "Connected! Response: \(result.prefix(100))"
        } catch {
            testResult = "Failed: \(error.localizedDescription)"
        }

        isTesting = false
    }

    func getSettings(modelContext: ModelContext) -> UserSettings {
        let descriptor = FetchDescriptor<UserSettings>()
        if let existing = try? modelContext.fetch(descriptor).first {
            return existing
        }
        let settings = UserSettings()
        modelContext.insert(settings)
        try? modelContext.save()
        return settings
    }
}
