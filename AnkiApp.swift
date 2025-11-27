import SwiftUI
import SwiftData

@main
struct AnkiApp: App {
    let modelContainer: ModelContainer
    
    init() {
        do {
            let schema = Schema([
                Deck.self,
                Card.self,
                ReviewLog.self
            ])
            
            let modelConfiguration = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false,
                allowsSave: true
            )
            
            modelContainer = try ModelContainer(
                for: schema,
                configurations: [modelConfiguration]
            )
        } catch {
            fatalError("Could not initialize ModelContainer: \(error)")
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .modelContainer(modelContainer)
        }
    }
}
