//
//  AddDeckView.swift
//  Anki
//
//  View for creating a new deck
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct AddDeckView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var name = ""
    @State private var descriptionText = ""
    @State private var selectedColor = "#007AFF"
    
    @State private var isImporting = false
    @State private var importedCards: [(front: String, back: String)] = []
    @State private var importedFileName: String?
    
    private let colors = [
        "#007AFF", "#34C759", "#FF9500", "#FF3B30",
        "#AF52DE", "#5856D6", "#FF2D55", "#00C7BE",
        "#FFD60A", "#8E8E93"
    ]
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Deck Name", text: $name)
                    TextField("Description (optional)", text: $descriptionText, axis: .vertical)
                        .lineLimit(3...6)
                }
                
                Section("Import Cards") {
                    Button(action: { isImporting = true }) {
                        HStack {
                            Image(systemName: "square.and.arrow.down")
                            Text("Import from CSV")
                        }
                    }
                    
                    if !importedCards.isEmpty {
                        HStack {
                            Text("\(importedCards.count) cards loaded")
                            Spacer()
                            if let name = importedFileName {
                                Text(name)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
                
                Section("Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                        ForEach(colors, id: \.self) { color in
                            Circle()
                                .fill(Color(hex: color) ?? .blue)
                                .frame(width: 40, height: 40)
                                .overlay {
                                    if selectedColor == color {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(.white)
                                            .font(.caption.bold())
                                    }
                                }
                                .onTapGesture {
                                    selectedColor = color
                                    HapticManager.shared.selection()
                                }
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
            .navigationTitle("New Deck")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        createDeck()
                    }
                    .disabled(name.isEmpty)
                }
            }
            .fileImporter(
                isPresented: $isImporting,
                allowedContentTypes: [.commaSeparatedText, .plainText],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    do {
                        let cards = try DeckImporter.parseCSV(at: url)
                        importedCards = cards
                        importedFileName = url.lastPathComponent
                        HapticManager.shared.reviewGood()
                        createDeck()
                    } catch {
                        print("Error importing file: \(error.localizedDescription)")
                        HapticManager.shared.error()
                    }
                case .failure(let error):
                    print("Error importing file: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func createDeck() {
        let deck = Deck(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            descriptionText: descriptionText.trimmingCharacters(in: .whitespacesAndNewlines),
            color: selectedColor
        )
        
        modelContext.insert(deck)
        
        // Add imported cards
        for (front, back) in importedCards {
            let card = Card(front: front, back: back, deck: deck)
            modelContext.insert(card)
        }
        
        try? modelContext.save()
        
        HapticManager.shared.buttonTap()
        dismiss()
    }
}

// MARK: - Edit Deck View

struct EditDeckView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @Bindable var deck: Deck
    
    @State private var name: String
    @State private var descriptionText: String
    @State private var selectedColor: String
    
    private let colors = [
        "#007AFF", "#34C759", "#FF9500", "#FF3B30",
        "#AF52DE", "#5856D6", "#FF2D55", "#00C7BE",
        "#FFD60A", "#8E8E93"
    ]
    
    init(deck: Deck) {
        self.deck = deck
        _name = State(initialValue: deck.name)
        _descriptionText = State(initialValue: deck.descriptionText)
        _selectedColor = State(initialValue: deck.color)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Deck Name", text: $name)
                    TextField("Description (optional)", text: $descriptionText, axis: .vertical)
                        .lineLimit(3...6)
                }
                
                Section("Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                        ForEach(colors, id: \.self) { color in
                            Circle()
                                .fill(Color(hex: color) ?? .blue)
                                .frame(width: 40, height: 40)
                                .overlay {
                                    if selectedColor == color {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(.white)
                                            .font(.caption.bold())
                                    }
                                }
                                .onTapGesture {
                                    selectedColor = color
                                    HapticManager.shared.selection()
                                }
                        }
                    }
                    .padding(.vertical, 8)
                }
                
                Section {
                    HStack {
                        Text("Total Cards")
                        Spacer()
                        Text("\(deck.totalCards)")
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack {
                        Text("Created")
                        Spacer()
                        Text(deck.createdAt, style: .date)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Edit Deck")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveDeck()
                    }
                    .disabled(name.isEmpty)
                }
            }
        }
    }
    
    private func saveDeck() {
        deck.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        deck.descriptionText = descriptionText.trimmingCharacters(in: .whitespacesAndNewlines)
        deck.color = selectedColor
        
        try? modelContext.save()
        
        HapticManager.shared.buttonTap()
        dismiss()
    }
}

#Preview {
    AddDeckView()
        .modelContainer(for: [Deck.self, Card.self, ReviewLog.self], inMemory: true)
}
