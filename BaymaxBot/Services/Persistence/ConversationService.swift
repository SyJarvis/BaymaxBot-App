import Foundation
import SwiftData

final class ConversationService {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func fetchAllConversations() -> [Conversation] {
        let descriptor = FetchDescriptor<Conversation>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func deleteConversation(_ conversation: Conversation) {
        modelContext.delete(conversation)
        try? modelContext.save()
    }

    func deleteConversations(at offsets: IndexSet, in conversations: [Conversation]) {
        for index in offsets {
            modelContext.delete(conversations[index])
        }
        try? modelContext.save()
    }

    func searchConversations(query: String) -> [Conversation] {
        let descriptor = FetchDescriptor<Conversation>(
            predicate: #Predicate<Conversation> { conversation in
                conversation.title.contains(query) ||
                conversation.lastMessage.contains(query)
            },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func save() {
        try? modelContext.save()
    }

    func createConversation() -> Conversation {
        let conversation = Conversation()
        modelContext.insert(conversation)
        try? modelContext.save()
        return conversation
    }
}
