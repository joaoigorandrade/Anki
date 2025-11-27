import Foundation
import SwiftData

@Model
final class Card {
    var id: UUID
    var front: String
    var back: String
    var createdAt: Date
    var modifiedAt: Date

    var frontImageFilename: String?
    var backImageFilename: String?
    var audioFilename: String?

    var occlusionRects: [OcclusionRect]

    var status: CardStatus
    var interval: Double
    var easeFactor: Double
    var repetitions: Int
    var nextReviewDate: Date
    var lapses: Int

    var stability: Double
    var difficulty: Double

    var deck: Deck?

    @Relationship(deleteRule: .cascade, inverse: \ReviewLog.card)
    var reviewLogs: [ReviewLog] = []

    var isDue: Bool {
        nextReviewDate <= Date()
    }

    init(
        front: String,
        back: String,
        deck: Deck? = nil
    ) {
        self.id = UUID()
        self.front = front
        self.back = back
        self.createdAt = Date()
        self.modifiedAt = Date()
        self.occlusionRects = []
        self.status = .new
        self.interval = 0
        self.easeFactor = 2.5
        self.repetitions = 0
        self.nextReviewDate = Date()
        self.lapses = 0
        self.stability = 0
        self.difficulty = 0
        self.deck = deck
    }
}

extension Card {
    func applyReview(result: SpacedRepetitionAlgorithm.ReviewResult) {
        self.status = result.newStatus
        self.interval = result.newInterval
        self.easeFactor = result.newEaseFactor
        self.nextReviewDate = result.nextReviewDate
        self.modifiedAt = Date()

        if result.newStatus == .relearning {
            self.lapses += 1
        }

        if result.newStatus == .review && self.status != .review {
            self.repetitions += 1
        }
    }
}
