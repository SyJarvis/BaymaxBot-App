import Foundation
import SwiftData

@MainActor
final class ConversationListViewModel: ObservableObject {
    @Published var conversations: [Conversation] = []
    @Published var searchText: String = ""

    private let conversationService: ConversationService

    init(conversationService: ConversationService) {
        self.conversationService = conversationService
    }

    func loadConversations() {
        conversations = conversationService.fetchAllConversations()
    }

    func filteredConversations() -> [Conversation] {
        if searchText.isEmpty {
            return conversations
        }
        return conversations.filter { conversation in
            conversation.title.localizedCaseInsensitiveContains(searchText) ||
            conversation.lastMessage.localizedCaseInsensitiveContains(searchText)
        }
    }

    func deleteConversation(_ conversation: Conversation) {
        conversationService.deleteConversation(conversation)
        loadConversations()
    }

    func deleteConversations(at offsets: IndexSet) {
        let filtered = filteredConversations()
        conversationService.deleteConversations(at: offsets, in: filtered)
        loadConversations()
    }
}
