//
//  DeckDetailView.swift
//  Anki
//
//  Shows all cards in a deck with management options
//

import SwiftUI
import SwiftData

struct DeckDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var deck: Deck
    
    @State private var showingAddCard = false
    @State private var searchText = ""
    @State private var sortOrder: SortOrder = .created
    @State private var cardToEdit: Card?
    @State private var cardToDelete: Card?
    @State private var showingDeleteAlert = false
    
    enum SortOrder: String, CaseIterable {
        case created = "Created"
        case modified = "Modified"
        case due = "Due Date"
        case alphabetical = "Alphabetical"
    }
    
    var filteredCards: [Card] {
        var cards = deck.cards
        
        // Filter by search
        if !searchText.isEmpty {
            cards = cards.filter {
                $0.front.localizedCaseInsensitiveContains(searchText) ||
                $0.back.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        // Sort
        switch sortOrder {
        case .created:
            cards.sort { $0.createdAt > $1.createdAt }
        case .modified:
            cards.sort { $0.modifiedAt > $1.modifiedAt }
        case .due:
            cards.sort { $0.nextReviewDate < $1.nextReviewDate }
        case .alphabetical:
            cards.sort { $0.front.localizedCompare($1.front) == .orderedAscending }
        }
        
        return cards
    }
    
    var body: some View {
        Group {
            if deck.cards.isEmpty {
                emptyState
            } else {
                cardList
            }
        }
        .navigationTitle(deck.name)
        .searchable(text: $searchText, prompt: "Search cards")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Picker("Sort by", selection: $sortOrder) {
                        ForEach(SortOrder.allCases, id: \.self) { order in
                            Text(order.rawValue).tag(order)
                        }
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                }
            }
            
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingAddCard = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddCard) {
            AddCardView(deck: deck)
        }
        .sheet(item: $cardToEdit) { card in
            EditCardView(card: card)
        }
        .alert("Delete Card", isPresented: $showingDeleteAlert, presenting: cardToDelete) { card in
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                deleteCard(card)
            }
        } message: { _ in
            Text("Are you sure you want to delete this card?")
        }
    }
    
    // MARK: - Empty State
    
    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Cards", systemImage: "rectangle.on.rectangle")
        } description: {
            Text("Add cards to start studying")
        } actions: {
            Button {
                showingAddCard = true
            } label: {
                Text("Add Card")
            }
            .buttonStyle(.borderedProminent)
        }
    }
    
    // MARK: - Card List
    
    private var cardList: some View {
        List {
            ForEach(filteredCards) { card in
                CardRow(card: card)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        cardToEdit = card
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            cardToDelete = card
                            showingDeleteAlert = true
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                    .swipeActions(edge: .leading) {
                        Button {
                            cardToEdit = card
                        } label: {
                            Label("Edit", systemImage: "pencil")
                        }
                        .tint(.blue)
                    }
            }
        }
        .listStyle(.plain)
    }
    
    // MARK: - Actions
    
    private func deleteCard(_ card: Card) {
        // Delete associated media
        if let filename = card.frontImageFilename {
            ImageManager.shared.deleteImage(filename: filename)
        }
        if let filename = card.backImageFilename {
            ImageManager.shared.deleteImage(filename: filename)
        }
        
        modelContext.delete(card)
        try? modelContext.save()
    }
}

// MARK: - Card Row

struct CardRow: View {
    let card: Card
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Front preview
            HStack {
                if card.frontImageFilename != nil {
                    Image(systemName: "photo")
                        .foregroundStyle(.secondary)
                }
                
                Text(card.front)
                    .lineLimit(2)
                
                Spacer()
                
                statusBadge
            }
            
            // Back preview
            Text(card.back)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            
            // Status info
            HStack {
                if card.status != .new {
                    Text("Interval: \(formatInterval(card.interval))")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                
                Spacer()
                
                if card.isDue {
                    Text("Due")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                } else {
                    Text("Due: \(card.nextReviewDate, style: .relative)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(.vertical, 4)
    }
    
    @ViewBuilder
    private var statusBadge: some View {
        switch card.status {
        case .new:
            Text("NEW")
                .font(.caption2.bold())
                .foregroundStyle(.blue)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.blue.opacity(0.1))
                .clipShape(Capsule())
        case .learning:
            Text("LEARNING")
                .font(.caption2.bold())
                .foregroundStyle(.orange)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.orange.opacity(0.1))
                .clipShape(Capsule())
        case .review:
            Text("REVIEW")
                .font(.caption2.bold())
                .foregroundStyle(.green)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.green.opacity(0.1))
                .clipShape(Capsule())
        case .relearning:
            Text("RELEARN")
                .font(.caption2.bold())
                .foregroundStyle(.red)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.red.opacity(0.1))
                .clipShape(Capsule())
        }
    }
    
    private func formatInterval(_ days: Double) -> String {
        if days < 1 {
            let minutes = Int(days * 24 * 60)
            return "\(max(1, minutes))m"
        } else if days < 30 {
            return "\(Int(ceil(days)))d"
        } else if days < 365 {
            return String(format: "%.1fmo", days / 30)
        } else {
            return String(format: "%.1fy", days / 365)
        }
    }
}

#Preview {
    NavigationStack {
        DeckDetailView(deck: Deck(name: "Test Deck"))
    }
    .modelContainer(for: [Deck.self, Card.self, ReviewLog.self], inMemory: true)
}
