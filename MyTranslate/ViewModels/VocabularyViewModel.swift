import Foundation
import SwiftData

@MainActor @Observable
final class VocabularyViewModel {
    var allCards: [VocabularyCard] = []
    var dueCards: [VocabularyCard] = []
    var currentCardIndex = 0
    var isFlipped = false
    var isInSession = false
    var sessionComplete = false
    var error: String?

    // Stats
    var todayReviewCount = 0
    var totalCards = 0
    var dueCount = 0

    private let srsService = SRSService.shared

    func loadCards(modelContext: ModelContext) {
        let descriptor = FetchDescriptor<VocabularyCard>(
            sortBy: [SortDescriptor(\.due)]
        )
        allCards = (try? modelContext.fetch(descriptor)) ?? []
        totalCards = allCards.count
        dueCards = allCards.filter { $0.isDue }
        dueCount = dueCards.count

        // Count today's reviews
        let today = Calendar.current.startOfDay(for: Date())
        let reviewDescriptor = FetchDescriptor<ReviewRecord>(
            predicate: #Predicate { $0.reviewedAt >= today }
        )
        todayReviewCount = (try? modelContext.fetchCount(reviewDescriptor)) ?? 0
    }

    func startSession() {
        guard !dueCards.isEmpty else { return }
        currentCardIndex = 0
        isFlipped = false
        isInSession = true
        sessionComplete = false
    }

    var currentCard: VocabularyCard? {
        guard isInSession, currentCardIndex < dueCards.count else { return nil }
        return dueCards[currentCardIndex]
    }

    func flipCard() {
        isFlipped = true
    }

    func rateCard(_ rating: Int, modelContext: ModelContext) {
        guard let card = currentCard else { return }

        let result = srsService.review(card: card, rating: rating)

        // Update card
        card.due = result.due
        card.stability = result.stability
        card.difficulty = result.difficulty
        card.reps = result.reps
        card.lapses = result.lapses
        card.fsrsState = result.state

        // Save review record
        let review = ReviewRecord(
            rating: rating,
            scheduledDays: result.scheduledDays,
            elapsedDays: result.elapsedDays
        )
        review.card = card
        modelContext.insert(review)
        try? modelContext.save()

        todayReviewCount += 1

        // Next card
        isFlipped = false
        currentCardIndex += 1
        if currentCardIndex >= dueCards.count {
            sessionComplete = true
            isInSession = false
        }
    }

    func previewDueDates(for card: VocabularyCard) -> [Int: Date] {
        srsService.previewScheduling(card: card)
    }

    func deleteCard(_ card: VocabularyCard, modelContext: ModelContext) {
        modelContext.delete(card)
        try? modelContext.save()
        loadCards(modelContext: modelContext)
    }
}
