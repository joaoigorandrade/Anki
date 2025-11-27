import SwiftUI

struct TodaySummaryCard: View {
    let decks: [Deck]

    var totalDue: Int {
        decks.reduce(0) { $0 + $1.dueCards }
    }

    var totalNew: Int {
        decks.reduce(0) { $0 + $1.newCards }
    }

    var totalReview: Int {
        decks.reduce(0) { $0 + $1.reviewCards }
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Today")
                    .font(.headline)
                Spacer()
                Text("\(totalDue) cards due")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 20) {
                StatBadge(title: "New", count: totalNew, color: .blue)
                StatBadge(title: "Learning", count: decks.reduce(0) { $0 + $1.learningCards }, color: .orange)
                StatBadge(title: "Review", count: totalReview, color: .green)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }
}
