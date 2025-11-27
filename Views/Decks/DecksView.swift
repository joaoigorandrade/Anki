import SwiftUI
import SwiftData

struct DecksView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Deck.createdAt, order: .reverse) private var decks: [Deck]
    @State private var viewModel = DecksViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if decks.isEmpty {
                    emptyState
                } else {
                    deckList
                }
            }
            .navigationTitle("Decks")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        viewModel.showingAddDeck = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $viewModel.showingAddDeck) {
                AddDeckView()
            }
            .sheet(item: $viewModel.deckToEdit) { deck in
                EditDeckView(deck: deck)
            }
            .fullScreenCover(isPresented: $viewModel.showingStudySession) {
                if let deck = viewModel.selectedDeck {
                    StudySessionView(deck: deck)
                }
            }
            .alert("Delete Deck", isPresented: $viewModel.showingDeleteAlert, presenting: viewModel.deckToDelete) { deck in
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    viewModel.deleteDeck(deck, from: modelContext)
                }
            } message: { deck in
                Text("Are you sure you want to delete '\(deck.name)'? This will delete all \(deck.totalCards) cards in the deck.")
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Decks", systemImage: "rectangle.stack")
        } description: {
            Text("Create your first deck to start studying")
        } actions: {
            Button {
                viewModel.showingAddDeck = true
            } label: {
                Text("Create Deck")
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var deckList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                TodaySummaryCard(decks: decks)
                    .padding(.horizontal)

                ForEach(decks) { deck in
                    DeckCard(deck: deck)
                        .padding(.horizontal)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            viewModel.selectDeckForStudy(deck)
                        }
                        .contextMenu {
                            Button {
                                viewModel.selectDeckForEdit(deck)
                            } label: {
                                Label("Edit", systemImage: "pencil")
                            }

                            NavigationLink {
                                DeckDetailView(deck: deck)
                            } label: {
                                Label("View Cards", systemImage: "list.bullet")
                            }

                            Divider()

                            Button(role: .destructive) {
                                viewModel.selectDeckForDeletion(deck)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
            }
            .padding(.vertical)
        }
    }
}

#Preview {
    DecksView()
        .modelContainer(for: [Deck.self, Card.self, ReviewLog.self], inMemory: true)
}
