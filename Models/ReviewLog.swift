import Foundation
import SwiftData

@Model
final class ReviewLog {
    var id: UUID
    var reviewedAt: Date
    var rating: ReviewRating
    var intervalBefore: Double
    var intervalAfter: Double
    var easeFactorBefore: Double
    var easeFactorAfter: Double
    var reviewDuration: TimeInterval

    var card: Card?

    init(
        card: Card,
        rating: ReviewRating,
        intervalBefore: Double,
        intervalAfter: Double,
        easeFactorBefore: Double,
        easeFactorAfter: Double,
        reviewDuration: TimeInterval
    ) {
        self.id = UUID()
        self.reviewedAt = Date()
        self.rating = rating
        self.intervalBefore = intervalBefore
        self.intervalAfter = intervalAfter
        self.easeFactorBefore = easeFactorBefore
        self.easeFactorAfter = easeFactorAfter
        self.reviewDuration = reviewDuration
        self.card = card
    }
}
