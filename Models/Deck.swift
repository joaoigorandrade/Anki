import Foundation
import SwiftData

@Model
final class Deck {
    var id: UUID
    var name: String
    var descriptionText: String
    var createdAt: Date
    var color: String

    @Relationship(deleteRule: .cascade, inverse: \Card.deck)
    var cards: [Card] = []

    var totalCards: Int {
        cards.count
    }

    var newCards: Int {
        cards.filter { $0.status == .new }.count
    }

    var learningCards: Int {
        cards.filter { $0.status == .learning }.count
    }

    var reviewCards: Int {
        cards.filter { $0.status == .review && $0.nextReviewDate <= Date() }.count
    }

    var dueCards: Int {
        cards.filter { $0.isDue }.count
    }

    init(
        name: String,
        descriptionText: String = "",
        color: String = "#007AFF"
    ) {
        self.id = UUID()
        self.name = name
        self.descriptionText = descriptionText
        self.createdAt = Date()
        self.color = color
    }
}
