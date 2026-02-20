import SwiftUI
import SwiftData

@main
struct BaymaxBotApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .modelContainer(persistenceController.container)
                .tint(.black)
        }
    }
}

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        ChatView(modelContext: modelContext)
    }
}

#Preview {
    ContentView()
        .modelContainer(PersistenceController.preview.container)
}
