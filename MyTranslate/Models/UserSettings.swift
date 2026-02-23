import Foundation
import SwiftData

@Model
final class UserSettings {
    var apiKey: String  // Legacy fallback. Primary storage is in macOS Keychain.
    var endpoint: String
    var model: String
    var provider: String = "" // AIProvider.rawValue; empty = auto-detect from endpoint
    var sourceLanguageCode: String
    var targetLanguageCode: String
    var ttsEnabled: Bool
    var ttsRate: Float
    var createdAt: Date

    init(
        apiKey: String = "",
        endpoint: String = Constants.AI.defaultEndpoint,
        model: String = Constants.AI.defaultModel,
        provider: String = AIProvider.openAI.rawValue,
        sourceLanguageCode: String = "en",
        targetLanguageCode: String = "ru",
        ttsEnabled: Bool = true,
        ttsRate: Float = 0.5
    ) {
        self.apiKey = apiKey
        self.endpoint = endpoint
        self.model = model
        self.provider = provider
        self.sourceLanguageCode = sourceLanguageCode
        self.targetLanguageCode = targetLanguageCode
        self.ttsEnabled = ttsEnabled
        self.ttsRate = ttsRate
        self.createdAt = Date()
    }

    /// Resolved provider — auto-detects from endpoint for existing saved settings
    /// that pre-date the provider field.
    var aiProvider: AIProvider {
        if let p = AIProvider(rawValue: provider) { return p }
        return AIProvider.detect(from: endpoint)
    }
}
