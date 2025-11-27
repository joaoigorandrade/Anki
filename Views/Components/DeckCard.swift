import SwiftUI

struct DeckCard: View {
    let deck: Deck

    var body: some View {
        HStack(spacing: 16) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(hex: deck.color) ?? .blue)
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 4) {
                Text(deck.name)
                    .font(.headline)

                if !deck.descriptionText.isEmpty {
                    Text(deck.descriptionText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }


            Spacer()

            HStack(spacing: 12) {
                if deck.newCards > 0 {
                    Text("\(deck.newCards)")
                        .font(.subheadline.bold())
                        .foregroundStyle(.blue)
                }

                if deck.learningCards > 0 {
                    Text("\(deck.learningCards)")
                        .font(.subheadline.bold())
                        .foregroundStyle(.orange)
                }

                if deck.reviewCards > 0 {
                    Text("\(deck.reviewCards)")
                        .font(.subheadline.bold())
                        .foregroundStyle(.green)
                }

                if deck.dueCards == 0 {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
            }

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }
}
