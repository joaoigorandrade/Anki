import Foundation

enum CardStatus: String, Codable {
    case new = "new"
    case learning = "learning"
    case review = "review"
    case relearning = "relearning"
}
