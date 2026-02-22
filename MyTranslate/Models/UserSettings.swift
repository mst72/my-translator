import Foundation
import SwiftData

@Model
final class UserSettings {
    var apiKey: String
    var endpoint: String
    var model: String
    var sourceLanguageCode: String
    var targetLanguageCode: String
    var ttsEnabled: Bool
    var ttsRate: Float
    var createdAt: Date

    init(
        apiKey: String = "",
        endpoint: String = Constants.AI.defaultEndpoint,
        model: String = Constants.AI.defaultModel,
        sourceLanguageCode: String = "en",
        targetLanguageCode: String = "ru",
        ttsEnabled: Bool = true,
        ttsRate: Float = 0.5
    ) {
        self.apiKey = apiKey
        self.endpoint = endpoint
        self.model = model
        self.sourceLanguageCode = sourceLanguageCode
        self.targetLanguageCode = targetLanguageCode
        self.ttsEnabled = ttsEnabled
        self.ttsRate = ttsRate
        self.createdAt = Date()
    }
}
