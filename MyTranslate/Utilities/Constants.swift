import Foundation

enum Constants {
    enum DIAL {
        static let defaultEndpoint = "https://ai-proxy.lab.epam.com"
        static let apiVersion = "2024-02-01"
        static let defaultModel = "claude-sonnet-4-5@20250929"
    }

    enum AI {
        static let translationTemperature: Double = 0.3
        static let discussionTemperature: Double = 0.7
        static let exerciseTemperature: Double = 0.8
        static let maxTranslationTokens = 4000
        static let maxDiscussionTokens = 2000
        static let maxExerciseTokens = 3000
    }

    enum SRS {
        static let maxNewCardsPerDay = 20
        static let maxReviewsPerDay = 100
    }

    enum App {
        static let appName = "MyTranslate"
    }
}
