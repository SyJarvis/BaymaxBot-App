import Foundation
import SwiftData

@Model
final class Conversation {
    var id: String
    var title: String
    var createdAt: Date
    var updatedAt: Date
    var lastMessage: String
    @Relationship(deleteRule: .cascade)
    var messages: [Message]

    init(title: String = "新对话") {
        self.id = "conv_\(UUID().uuidString)"
        self.title = title
        self.createdAt = Date()
        self.updatedAt = Date()
        self.lastMessage = ""
        self.messages = []
    }

    func updateTitleIfNeeded() {
        if title == "新对话",
           let firstUserMessage = messages.first(where: { $0.role == .user }) {
            let content = firstUserMessage.content
            title = String(content.prefix(20)) + (content.count > 20 ? "..." : "")
        }
    }
}

@Model
final class Message {
    var id: String
    var role: MessageRole
    var content: String
    var timestamp: Date
    var imageData: String?
    var fileData: Data?
    @Relationship(inverse: \Conversation.messages)
    var conversation: Conversation?

    init(role: MessageRole, content: String, imageData: String? = nil, fileData: Data? = nil) {
        self.id = UUID().uuidString
        self.role = role
        self.content = content
        self.timestamp = Date()
        self.imageData = imageData
        self.fileData = fileData
    }
}

enum MessageRole: String, Codable {
    case user
    case assistant
}
