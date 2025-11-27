import Foundation

enum ReviewRating: Int, Codable, CaseIterable {
    case again = 1
    case hard = 2
    case good = 3
    case easy = 4

    var title: String {
        switch self {
        case .again: return "Again"
        case .hard: return "Hard"
        case .good: return "Good"
        case .easy: return "Easy"
        }
    }

    var color: String {
        switch self {
        case .again: return "#FF3B30"
        case .hard: return "#FF9500"
        case .good: return "#34C759"
        case .easy: return "#007AFF"
        }
    }
}
