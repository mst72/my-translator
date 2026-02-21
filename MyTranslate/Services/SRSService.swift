import Foundation
import SwiftFSRS

@MainActor @Observable
final class SRSService {
    static let shared = SRSService()

    private let scheduler: any Scheduler = SchedulerType.longTerm.implementation

    struct SchedulingResult {
        let due: Date
        let stability: Double
        let difficulty: Double
        let reps: Int
        let lapses: Int
        let state: Int
        let scheduledDays: Double
        let elapsedDays: Double
    }

    func review(card: VocabularyCard, rating: Int) -> SchedulingResult {
        let fsrsCard = toFSRSCard(card)
        let fsrsRating = toFSRSRating(rating)

        let result = scheduler.schedule(
            card: fsrsCard,
            algorithm: .v5,
            reviewRating: fsrsRating,
            reviewTime: Date()
        )

        let updated = result.postReviewCard

        return SchedulingResult(
            due: updated.due,
            stability: updated.stability,
            difficulty: updated.difficulty,
            reps: updated.reps,
            lapses: updated.lapses,
            state: statusToInt(updated.status),
            scheduledDays: updated.scheduledDays,
            elapsedDays: updated.elapsedDays
        )
    }

    func previewScheduling(card: VocabularyCard) -> [Int: Date] {
        let fsrsCard = toFSRSCard(card)
        var result: [Int: Date] = [:]

        for r in 1...4 {
            let fsrsRating = toFSRSRating(r)
            let scheduled = scheduler.schedule(
                card: fsrsCard,
                algorithm: .v5,
                reviewRating: fsrsRating,
                reviewTime: Date()
            )
            result[r] = scheduled.postReviewCard.due
        }
        return result
    }

    private func toFSRSCard(_ card: VocabularyCard) -> Card {
        Card(
            due: card.due,
            stability: card.stability,
            difficulty: card.difficulty,
            elapsedDays: 0,
            scheduledDays: 0,
            reps: card.reps,
            lapses: card.lapses,
            status: intToStatus(card.fsrsState)
        )
    }

    private func toFSRSRating(_ rating: Int) -> Rating {
        switch rating {
        case 1: return .again
        case 2: return .hard
        case 3: return .good
        case 4: return .easy
        default: return .good
        }
    }

    private func statusToInt(_ status: Status) -> Int {
        switch status {
        case .new: return 0
        case .learning: return 1
        case .review: return 2
        case .relearning: return 3
        }
    }

    private func intToStatus(_ value: Int) -> Status {
        switch value {
        case 0: return .new
        case 1: return .learning
        case 2: return .review
        case 3: return .relearning
        default: return .new
        }
    }
}
