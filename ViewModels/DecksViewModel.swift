import Foundation
import SwiftData

@Observable
final class DecksViewModel {
    var selectedDeck: Deck?
    var deckToEdit: Deck?
    var deckToDelete: Deck?
    var showingAddDeck = false
    var showingStudySession = false
    var showingDeleteAlert = false

    func selectDeckForStudy(_ deck: Deck) {
        selectedDeck = deck
        showingStudySession = true
    }

    func selectDeckForEdit(_ deck: Deck) {
        deckToEdit = deck
    }

    func selectDeckForDeletion(_ deck: Deck) {
        deckToDelete = deck
        showingDeleteAlert = true
    }

    @MainActor func deleteDeck(_ deck: Deck, from modelContext: ModelContext) {
        for card in deck.cards {
            if let filename = card.frontImageFilename {
                ImageManager.shared.deleteImage(filename: filename)
            }
            if let filename = card.backImageFilename {
                ImageManager.shared.deleteImage(filename: filename)
            }
        }

        modelContext.delete(deck)
        try? modelContext.save()
    }
}
