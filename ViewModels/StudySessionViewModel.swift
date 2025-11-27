import Foundation
import SwiftData

@Observable
final class StudySessionViewModel {
    var dueCards: [Card] = []
    var currentIndex = 0
    var isFlipped = false
    var cardStartTime: Date = Date()
    var sessionStats = SessionStats()
    var showingResults = false

    private let algorithm = SpacedRepetitionAlgorithm()

    var currentCard: Card? {
        guard currentIndex < dueCards.count else { return nil }
        return dueCards[currentIndex]
    }

    var progress: Double {
        guard !dueCards.isEmpty else { return 0 }
        return Double(currentIndex) / Double(dueCards.count)
    }

    var remainingCards: Int {
        dueCards.count - currentIndex
    }

    func loadDueCards(from deck: Deck) {
        dueCards = deck.cards.filter { $0.isDue || $0.status == .new }
        dueCards.shuffle()
        dueCards.sort { card1, card2 in
            cardPriority(card1) < cardPriority(card2)
        }
        cardStartTime = Date()
    }

    func flipCard() {
        isFlipped = true
    }

    @MainActor func rateCard(_ card: Card, rating: ReviewRating, modelContext: ModelContext) {
        let duration = Date().timeIntervalSince(cardStartTime)
        let oldInterval = card.interval
        let oldEaseFactor = card.easeFactor

        let result = algorithm.processReview(card: card, rating: rating)
        card.applyReview(result: result)

        let log = ReviewLog(
            card: card,
            rating: rating,
            intervalBefore: oldInterval,
            intervalAfter: result.newInterval,
            easeFactorBefore: oldEaseFactor,
            easeFactorAfter: result.newEaseFactor,
            reviewDuration: duration
        )
        modelContext.insert(log)

        updateSessionStats(rating: rating, duration: duration)
        HapticManager.shared.hapticForRating(rating)

        try? modelContext.save()

        moveToNextCard()
    }

    func previewIntervals(for card: Card) -> [ReviewRating: String] {
        algorithm.previewIntervals(for: card)
    }

    private func cardPriority(_ card: Card) -> Int {
        switch card.status {
        case .learning, .relearning: return 0
        case .new: return 1
        case .review: return 2
        }
    }

    private func updateSessionStats(rating: ReviewRating, duration: TimeInterval) {
        sessionStats.totalReviewed += 1
        switch rating {
        case .again: sessionStats.againCount += 1
        case .hard: sessionStats.hardCount += 1
        case .good: sessionStats.goodCount += 1
        case .easy: sessionStats.easyCount += 1
        }
        sessionStats.totalTime += duration
    }

    @MainActor private func moveToNextCard() {
        currentIndex += 1
        isFlipped = false
        cardStartTime = Date()

        if currentIndex >= dueCards.count {
            showingResults = true
            HapticManager.shared.sessionComplete()
        }
    }
}

struct SessionStats {
    var totalReviewed = 0
    var againCount = 0
    var hardCount = 0
    var goodCount = 0
    var easyCount = 0
    var totalTime: TimeInterval = 0

    var averageTime: TimeInterval {
        guard totalReviewed > 0 else { return 0 }
        return totalTime / Double(totalReviewed)
    }

    var retentionRate: Double {
        guard totalReviewed > 0 else { return 0 }
        return Double(goodCount + easyCount) / Double(totalReviewed)
    }
}
