import Foundation

enum Constants {
    enum AI {
        static let defaultEndpoint = ""
        static let defaultModel = "gpt-4o"
        static let apiVersion = "2024-02-01"  // used by DIAL only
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
