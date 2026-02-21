import Foundation
import SwiftData

@Model
final class ReviewRecord {
    var rating: Int // 1=Again, 2=Hard, 3=Good, 4=Easy
    var reviewedAt: Date
    var scheduledDays: Double
    var elapsedDays: Double

    var card: VocabularyCard?

    init(rating: Int, scheduledDays: Double = 0, elapsedDays: Double = 0) {
        self.rating = rating
        self.reviewedAt = Date()
        self.scheduledDays = scheduledDays
        self.elapsedDays = elapsedDays
    }

    var ratingDescription: String {
        switch rating {
        case 1: return "Again"
        case 2: return "Hard"
        case 3: return "Good"
        case 4: return "Easy"
        default: return "Unknown"
        }
    }
}
