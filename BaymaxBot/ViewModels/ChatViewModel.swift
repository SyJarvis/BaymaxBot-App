import Foundation
import Combine
import SwiftUI
import SwiftData

@MainActor
final class ChatViewModel: ObservableObject {
    @Published var inputMessage: String = ""
    @Published var messages: [Message] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var currentConversation: Conversation?

    private let chatAPIService: ChatAPIService
    private let conversationService: ConversationService
    private let modelContext: ModelContext
    private var streamTask: Task<Void, Never>?

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        self.conversationService = ConversationService(modelContext: modelContext)
        self.chatAPIService = ChatAPIService()
    }

    func loadConversation(id: String) {
        cancelStream()

        let descriptor = FetchDescriptor<Conversation>(
            predicate: #Predicate { $0.id == id }
        )
        if let conversation = try? modelContext.fetch(descriptor).first {
            currentConversation = conversation
            messages = conversation.messages.sorted(by: { $0.timestamp < $1.timestamp })
        }
    }

    func loadLatestConversation() {
        cancelStream()

        let conversations = conversationService.fetchAllConversations()
        if let latest = conversations.first {
            currentConversation = latest
            messages = latest.messages.sorted(by: { $0.timestamp < $1.timestamp })
        }
    }

    func createNewConversation() {
        cancelStream()

        let conversation = conversationService.createConversation()
        currentConversation = conversation
        messages = []
    }

    func sendMessage() async {
        guard !inputMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }

        let userContent = inputMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        inputMessage = ""

        // Cancel any ongoing stream
        cancelStream()

        // Ensure we have a conversation
        if currentConversation == nil {
            createNewConversation()
        }

        // Add user message
        let userMessage = Message(role: .user, content: userContent)
        addMessage(userMessage)
        isLoading = true
        errorMessage = nil

        // Create stream task
        streamTask = Task {
            do {
                let stream = try await chatAPIService.streamChat(
                    message: userContent,
                    conversationId: currentConversation?.id ?? ""
                )

                var assistantMessage: Message?

                for await chunk in stream {
                    guard !Task.isCancelled else {
                        break
                    }

                    if assistantMessage == nil {
                        assistantMessage = Message(role: .assistant, content: "")
                        addMessage(assistantMessage!)
                        isLoading = false
                    }

                    if chunk.status == .error {
                        errorMessage = chunk.error ?? "Unknown error"
                        isLoading = false
                        break
                    }

                    assistantMessage?.content += chunk.content

                    // Update UI
                    if let index = messages.firstIndex(where: { $0.id == assistantMessage?.id }) {
                        messages[index] = assistantMessage!
                    }
                }

                // Update conversation metadata
                await finishConversation(userMessage: userMessage)

            } catch {
                errorMessage = "发送失败: \(error.localizedDescription)"
                isLoading = false
            }
        }

        await streamTask?.value
    }

    private func addMessage(_ message: Message) {
        messages.append(message)
        if let conversation = currentConversation {
            conversation.messages.append(message)
        }
    }

    private func finishConversation(userMessage: Message) async {
        currentConversation?.updateTitleIfNeeded()
        currentConversation?.updatedAt = Date()
        if let lastAssistant = messages.last, lastAssistant.role == .assistant {
            currentConversation?.lastMessage = lastAssistant.content
        } else {
            currentConversation?.lastMessage = userMessage.content
        }
        conversationService.save()
    }

    func cancelStream() {
        streamTask?.cancel()
        streamTask = nil
        isLoading = false
    }

    func sendImage(data: Data) async {
        // Ensure we have a conversation
        if currentConversation == nil {
            createNewConversation()
        }

        // Convert image data to base64 for display or API
        let base64String = data.base64EncodedString()

        // Add user message with image indicator
        let userMessage = Message(role: .user, content: "[图片]", imageData: base64String)
        addMessage(userMessage)
        isLoading = true
        errorMessage = nil

        // Create stream task
        streamTask = Task {
            do {
                let stream = try await chatAPIService.streamChat(
                    message: "[图片]",
                    conversationId: currentConversation?.id ?? "",
                    imageData: data
                )

                var assistantMessage: Message?

                for await chunk in stream {
                    guard !Task.isCancelled else { break }

                    if assistantMessage == nil {
                        assistantMessage = Message(role: .assistant, content: "")
                        addMessage(assistantMessage!)
                        isLoading = false
                    }

                    if chunk.status == .error {
                        errorMessage = chunk.error ?? "Unknown error"
                        isLoading = false
                        break
                    }

                    assistantMessage?.content += chunk.content

                    if let index = messages.firstIndex(where: { $0.id == assistantMessage?.id }) {
                        messages[index] = assistantMessage!
                    }
                }

                await finishConversation(userMessage: userMessage)

            } catch {
                errorMessage = "发送图片失败: \(error.localizedDescription)"
                isLoading = false
            }
        }

        await streamTask?.value
    }

    func sendFile(url: URL) async {
        // Ensure we have a conversation
        if currentConversation == nil {
            createNewConversation()
        }

        // Read file data
        guard let fileData = try? Data(contentsOf: url) else {
            errorMessage = "无法读取文件"
            return
        }

        let fileName = url.lastPathComponent
        let fileSize = fileData.count

        // Add user message with file indicator
        let userMessage = Message(role: .user, content: "[文件: \(fileName)]", fileData: fileData)
        addMessage(userMessage)
        isLoading = true
        errorMessage = nil

        // Create stream task
        streamTask = Task {
            do {
                let stream = try await chatAPIService.streamChat(
                    message: "[文件: \(fileName)]",
                    conversationId: currentConversation?.id ?? "",
                    fileData: fileData
                )

                var assistantMessage: Message?

                for await chunk in stream {
                    guard !Task.isCancelled else { break }

                    if assistantMessage == nil {
                        assistantMessage = Message(role: .assistant, content: "")
                        addMessage(assistantMessage!)
                        isLoading = false
                    }

                    if chunk.status == .error {
                        errorMessage = chunk.error ?? "Unknown error"
                        isLoading = false
                        break
                    }

                    assistantMessage?.content += chunk.content

                    if let index = messages.firstIndex(where: { $0.id == assistantMessage?.id }) {
                        messages[index] = assistantMessage!
                    }
                }

                await finishConversation(userMessage: userMessage)

            } catch {
                errorMessage = "发送文件失败: \(error.localizedDescription)"
                isLoading = false
            }
        }

        await streamTask?.value
    }

    nonisolated deinit {
        Task { @MainActor in
            streamTask?.cancel()
        }
    }
}
