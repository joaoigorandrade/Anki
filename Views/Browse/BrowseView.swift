//
//  BrowseView.swift
//  Anki
//
//  Search and browse all cards across decks
//

import SwiftUI
import SwiftData

struct BrowseView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var allCards: [Card]
    @Query private var allDecks: [Deck]
    
    @State private var searchText = ""
    @State private var selectedDeck: Deck?
    @State private var selectedStatus: CardStatus?
    @State private var sortOrder: SortOrder = .created
    @State private var cardToEdit: Card?
    @State private var showingFilters = false
    
    enum SortOrder: String, CaseIterable {
        case created = "Created"
        case modified = "Modified"
        case due = "Due Date"
        case interval = "Interval"
        case ease = "Ease"
    }
    
    var filteredCards: [Card] {
        var cards = allCards
        
        // Filter by deck
        if let deck = selectedDeck {
            cards = cards.filter { $0.deck?.id == deck.id }
        }
        
        // Filter by status
        if let status = selectedStatus {
            cards = cards.filter { $0.status == status }
        }
        
        // Filter by search text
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
        case .interval:
            cards.sort { $0.interval > $1.interval }
        case .ease:
            cards.sort { $0.easeFactor > $1.easeFactor }
        }
        
        return cards
    }
    
    var body: some View {
        NavigationStack {
            Group {
                if allCards.isEmpty {
                    emptyState
                } else {
                    cardList
                }
            }
            .navigationTitle("Browse")
            .searchable(text: $searchText, prompt: "Search cards")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        // Sort options
                        Section("Sort by") {
                            Picker("Sort", selection: $sortOrder) {
                                ForEach(SortOrder.allCases, id: \.self) { order in
                                    Text(order.rawValue).tag(order)
                                }
                            }
                        }
                        
                        // Deck filter
                        Section("Deck") {
                            Button {
                                selectedDeck = nil
                            } label: {
                                HStack {
                                    Text("All Decks")
                                    if selectedDeck == nil {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                            
                            ForEach(allDecks) { deck in
                                Button {
                                    selectedDeck = deck
                                } label: {
                                    HStack {
                                        Text(deck.name)
                                        if selectedDeck?.id == deck.id {
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }
                        }
                        
                        // Status filter
                        Section("Status") {
                            Button {
                                selectedStatus = nil
                            } label: {
                                HStack {
                                    Text("All Statuses")
                                    if selectedStatus == nil {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                            
                            ForEach([CardStatus.new, .learning, .review, .relearning], id: \.self) { status in
                                Button {
                                    selectedStatus = status
                                } label: {
                                    HStack {
                                        Text(status.rawValue.capitalized)
                                        if selectedStatus == status {
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }
                        }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                    }
                }
            }
            .sheet(item: $cardToEdit) { card in
                EditCardView(card: card)
            }
        }
    }
    
    // MARK: - Empty State
    
    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Cards", systemImage: "rectangle.on.rectangle")
        } description: {
            Text("Create a deck and add cards to see them here")
        }
    }
    
    // MARK: - Card List
    
    private var cardList: some View {
        List {
            // Active filters display
            if selectedDeck != nil || selectedStatus != nil {
                activeFilters
            }
            
            // Results count
            Section {
                Text("\(filteredCards.count) card\(filteredCards.count == 1 ? "" : "s")")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            // Cards
            ForEach(filteredCards) { card in
                BrowseCardRow(card: card)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        cardToEdit = card
                    }
            }
            .onDelete(perform: deleteCards)
        }
        .listStyle(.insetGrouped)
    }
    
    // MARK: - Active Filters
    
    private var activeFilters: some View {
        Section {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    if let deck = selectedDeck {
                        FilterChip(
                            label: deck.name,
                            color: Color(hex: deck.color) ?? .blue
                        ) {
                            selectedDeck = nil
                        }
                    }
                    
                    if let status = selectedStatus {
                        FilterChip(
                            label: status.rawValue.capitalized,
                            color: statusColor(status)
                        ) {
                            selectedStatus = nil
                        }
                    }
                }
            }
        }
    }
    
    private func statusColor(_ status: CardStatus) -> Color {
        switch status {
        case .new: return .blue
        case .learning: return .orange
        case .review: return .green
        case .relearning: return .red
        }
    }
    
    // MARK: - Actions
    
    private func deleteCards(at offsets: IndexSet) {
        for index in offsets {
            let card = filteredCards[index]
            
            // Delete associated media
            if let filename = card.frontImageFilename {
                ImageManager.shared.deleteImage(filename: filename)
            }
            if let filename = card.backImageFilename {
                ImageManager.shared.deleteImage(filename: filename)
            }
            
            modelContext.delete(card)
        }
        
        try? modelContext.save()
    }
}

// MARK: - Browse Card Row

struct BrowseCardRow: View {
    let card: Card
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Deck name
            if let deck = card.deck {
                HStack(spacing: 4) {
                    Circle()
                        .fill(Color(hex: deck.color) ?? .blue)
                        .frame(width: 8, height: 8)
                    
                    Text(deck.name)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            // Front
            HStack {
                if card.frontImageFilename != nil {
                    Image(systemName: "photo")
                        .foregroundStyle(.secondary)
                        .font(.caption)
                }
                
                Text(card.front)
                    .lineLimit(2)
            }
            
            // Back
            Text(card.back)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            
            // Stats
            HStack {
                statusBadge
                
                Spacer()
                
                Text("Interval: \(formatInterval(card.interval))")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                
                Text("•")
                    .foregroundStyle(.tertiary)
                
                Text("Ease: \(Int(card.easeFactor * 100))%")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }
    
    @ViewBuilder
    private var statusBadge: some View {
        let (text, color) = statusInfo(card.status)
        
        Text(text)
            .font(.caption2.bold())
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.1))
            .clipShape(Capsule())
    }
    
    private func statusInfo(_ status: CardStatus) -> (String, Color) {
        switch status {
        case .new: return ("NEW", .blue)
        case .learning: return ("LEARNING", .orange)
        case .review: return ("REVIEW", .green)
        case .relearning: return ("RELEARN", .red)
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

// MARK: - Filter Chip

struct FilterChip: View {
    let label: String
    let color: Color
    let onRemove: () -> Void
    
    var body: some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.caption)
            
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .font(.caption)
            }
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(color.opacity(0.15))
        .clipShape(Capsule())
    }
}

#Preview {
    BrowseView()
        .modelContainer(for: [Deck.self, Card.self, ReviewLog.self], inMemory: true)
}
