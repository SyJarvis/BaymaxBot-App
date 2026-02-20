import Foundation
import SwiftData

final class PersistenceController {
    static let shared = PersistenceController()

    let container: ModelContainer

    init(inMemory: Bool = false) {
        let schema = Schema([Conversation.self, Message.self])
        let modelConfiguration = ModelConfiguration(isStoredInMemoryOnly: inMemory)

        do {
            container = try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }

    @MainActor
    static var preview: PersistenceController {
        let controller = PersistenceController(inMemory: true)
        let context = controller.container.mainContext

        // Sample data for previews
        let conversation = Conversation(title: "示例对话")
        let userMessage = Message(role: .user, content: "你好！")
        let assistantMessage = Message(role: .assistant, content: "你好！我是 BaymaxBot，有什么可以帮你的吗？")

        conversation.messages = [userMessage, assistantMessage]
        context.insert(conversation)

        return controller
    }
}
