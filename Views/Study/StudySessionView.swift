import SwiftUI
import SwiftData

struct StudySessionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let deck: Deck
    @State private var viewModel = StudySessionViewModel()

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                header

                progressBar

                Spacer()

                if let card = viewModel.currentCard {
                    FlashcardView(
                        card: card,
                        isFlipped: $viewModel.isFlipped,
                        onRate: { rating in
                            viewModel.rateCard(card, rating: rating, modelContext: modelContext)
                        }
                    )
                    .padding()
                } else if viewModel.showingResults {
                    SessionResultsView(stats: viewModel.sessionStats) {
                        dismiss()
                    }
                } else {
                    emptyState
                }

                Spacer()

                if viewModel.currentCard != nil {
                    bottomControls
                }
            }
        }
        .onAppear {
            viewModel.loadDueCards(from: deck)
        }
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.title3)
                    .foregroundStyle(.primary)
            }
            
            Spacer()
            
            VStack(spacing: 2) {
                Text(deck.name)
                    .font(.headline)

                Text("\(viewModel.remainingCards) remaining")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "xmark")
                .font(.title3)
                .opacity(0)
        }
        .padding()
    }

    private var progressBar: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Rectangle()
                    .fill(Color.secondary.opacity(0.2))

                Rectangle()
                    .fill(Color.green)
                    .frame(width: geometry.size.width * viewModel.progress)
            }
        }
        .frame(height: 4)
    }
    
    // MARK: - Empty State
    
    private var emptyState: some View {
        ContentUnavailableView {
            Label("All Done!", systemImage: "checkmark.circle.fill")
        } description: {
            Text("You've reviewed all due cards in this deck.")
        } actions: {
            Button("Close") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
        }
    }
    
    // MARK: - Bottom Controls
    
    private var bottomControls: some View {
        VStack(spacing: 16) {
            if !viewModel.isFlipped {
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        viewModel.flipCard()
                    }
                    HapticManager.shared.cardFlip()
                } label: {
                    Text("Show Answer")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .padding(.horizontal)
            } else {
                if let card = viewModel.currentCard {
                    RatingButtonsView(
                        card: card,
                        intervalPreviews: viewModel.previewIntervals(for: card)
                    ) { rating in
                        viewModel.rateCard(card, rating: rating, modelContext: modelContext)
                    }
                    .padding(.horizontal)
                }
            }
        }
        .padding(.bottom)
    }
    
}



struct FlashcardView: View {
    let card: Card
    @Binding var isFlipped: Bool
    let onRate: (ReviewRating) -> Void
    
    @State private var offset: CGSize = .zero
    @State private var rotation: Double = 0
    
    private let swipeThreshold: CGFloat = 100
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Back of card (answer)
                cardSide(
                    text: card.back,
                    imageFilename: card.backImageFilename,
                    isAnswer: true
                )
                .rotation3DEffect(
                    .degrees(isFlipped ? 0 : 180),
                    axis: (x: 0, y: 1, z: 0)
                )
                .opacity(isFlipped ? 1 : 0)
                
                // Front of card (question)
                cardSide(
                    text: card.front,
                    imageFilename: card.frontImageFilename,
                    isAnswer: false
                )
                .rotation3DEffect(
                    .degrees(isFlipped ? -180 : 0),
                    axis: (x: 0, y: 1, z: 0)
                )
                .opacity(isFlipped ? 0 : 1)
            }
            .offset(offset)
            .rotationEffect(.degrees(rotation))
            .gesture(
                DragGesture()
                    .onChanged { value in
                        offset = value.translation
                        rotation = Double(value.translation.width / 20)
                    }
                    .onEnded { value in
                        handleSwipeEnd(value: value, geometry: geometry)
                    }
            )
            .onTapGesture {
                if !isFlipped {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        isFlipped = true
                    }
                    HapticManager.shared.cardFlip()
                }
            }
        }
    }
    
    // MARK: - Card Side
    
    private func cardSide(text: String, imageFilename: String?, isAnswer: Bool) -> some View {
        VStack(spacing: 16) {
            // Status indicator
            HStack {
                if !isAnswer {
                    Text("Q")
                        .font(.caption.bold())
                        .foregroundStyle(.blue)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.1))
                        .clipShape(Capsule())
                } else {
                    Text("A")
                        .font(.caption.bold())
                        .foregroundStyle(.green)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.green.opacity(0.1))
                        .clipShape(Capsule())
                }
                
                Spacer()
                
                // Audio button
                AudioButton(text: text)
            }
            
            Spacer()
            
            // Image if present
            if let filename = imageFilename {
                CardImage(filename: filename, contentMode: .fit)
                    .frame(maxHeight: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            
            // Text content
            Text(text)
                .font(.title3)
                .multilineTextAlignment(.center)
            
            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.1), radius: 10, y: 5)
    }
    
    // MARK: - Swipe Handling
    
    private func handleSwipeEnd(value: DragGesture.Value, geometry: GeometryProxy) {
        let horizontalSwipe = value.translation.width
        let verticalSwipe = value.translation.height
        
        // Only process swipes when card is flipped
        guard isFlipped else {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                offset = .zero
                rotation = 0
            }
            return
        }
        
        // Determine swipe direction
        if abs(horizontalSwipe) > swipeThreshold {
            if horizontalSwipe > 0 {
                // Swipe right = Good
                dismissCard(direction: .right, rating: .good)
            } else {
                // Swipe left = Again
                dismissCard(direction: .left, rating: .again)
            }
        } else if abs(verticalSwipe) > swipeThreshold {
            if verticalSwipe < 0 {
                // Swipe up = Easy
                dismissCard(direction: .up, rating: .easy)
            } else {
                // Swipe down = Hard
                dismissCard(direction: .down, rating: .hard)
            }
        } else {
            // Return to center
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                offset = .zero
                rotation = 0
            }
        }
    }
    
    private func dismissCard(direction: SwipeDirection, rating: ReviewRating) {
        HapticManager.shared.swipeThreshold()
        
        withAnimation(.easeOut(duration: 0.3)) {
            switch direction {
            case .left:
                offset = CGSize(width: -500, height: 0)
                rotation = -30
            case .right:
                offset = CGSize(width: 500, height: 0)
                rotation = 30
            case .up:
                offset = CGSize(width: 0, height: -500)
            case .down:
                offset = CGSize(width: 0, height: 500)
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            onRate(rating)
            offset = .zero
            rotation = 0
        }
    }
}

enum SwipeDirection {
    case left, right, up, down
}

// MARK: - Rating Buttons View

struct RatingButtonsView: View {
    let card: Card
    let intervalPreviews: [ReviewRating: String]
    let onRate: (ReviewRating) -> Void

    var body: some View {
        HStack(spacing: 12) {
            ForEach(ReviewRating.allCases, id: \.self) { rating in
                RatingButton(
                    rating: rating,
                    interval: intervalPreviews[rating] ?? "",
                    action: { onRate(rating) }
                )
            }
        }
    }
}

// MARK: - Rating Button

struct RatingButton: View {
    let rating: ReviewRating
    let interval: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(rating.title)
                    .font(.subheadline.bold())
                
                Text(interval)
                    .font(.caption)
                    .opacity(0.8)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color(hex: rating.color) ?? .blue)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
}

// MARK: - Session Results View

struct SessionResultsView: View {
    let stats: SessionStats
    let onClose: () -> Void
    
    var body: some View {
        VStack(spacing: 24) {
            // Celebration icon
            Image(systemName: "party.popper.fill")
                .font(.system(size: 60))
                .foregroundStyle(.yellow)
            
            Text("Session Complete!")
                .font(.title.bold())
            
            // Stats grid
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                StatCard(title: "Reviewed", value: "\(stats.totalReviewed)", color: .blue)
                StatCard(title: "Retention", value: String(format: "%.0f%%", stats.retentionRate * 100), color: .green)
                StatCard(title: "Again", value: "\(stats.againCount)", color: .red)
                StatCard(title: "Avg Time", value: formatTime(stats.averageTime), color: .orange)
            }
            .padding(.horizontal)
            
            // Rating breakdown
            VStack(spacing: 8) {
                RatingBar(label: "Again", count: stats.againCount, total: stats.totalReviewed, color: .red)
                RatingBar(label: "Hard", count: stats.hardCount, total: stats.totalReviewed, color: .orange)
                RatingBar(label: "Good", count: stats.goodCount, total: stats.totalReviewed, color: .green)
                RatingBar(label: "Easy", count: stats.easyCount, total: stats.totalReviewed, color: .blue)
            }
            .padding()
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal)
            
            Button("Done") {
                onClose()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding()
    }
    
    private func formatTime(_ seconds: TimeInterval) -> String {
        if seconds < 60 {
            return String(format: "%.1fs", seconds)
        } else {
            return String(format: "%.1fm", seconds / 60)
        }
    }
}

// MARK: - Stat Card

struct StatCard: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2.bold())
                .foregroundStyle(color)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Rating Bar

struct RatingBar: View {
    let label: String
    let count: Int
    let total: Int
    let color: Color
    
    var percentage: Double {
        guard total > 0 else { return 0 }
        return Double(count) / Double(total)
    }
    
    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .frame(width: 50, alignment: .leading)
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.secondary.opacity(0.2))
                    
                    Rectangle()
                        .fill(color)
                        .frame(width: geometry.size.width * percentage)
                }
                .clipShape(RoundedRectangle(cornerRadius: 4))
            }
            .frame(height: 20)
            
            Text("\(count)")
                .font(.subheadline)
                .frame(width: 30, alignment: .trailing)
        }
    }
}

#Preview {
    StudySessionView(deck: Deck(name: "Test"))
        .modelContainer(for: [Deck.self, Card.self, ReviewLog.self], inMemory: true)
}
