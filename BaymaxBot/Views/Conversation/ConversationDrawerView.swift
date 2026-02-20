import SwiftUI
import SwiftData

struct ConversationDrawerView: View {
    @ObservedObject var viewModel: ChatViewModel
    @Binding var isDrawerOpen: Bool
    var onShowSettings: (() -> Void)? = nil
    @Environment(\.modelContext) private var modelContext
    @State private var searchText = ""
    @StateObject private var listViewModel: ConversationListViewModel

    @MainActor
    init(viewModel: ChatViewModel, isDrawerOpen: Binding<Bool>? = nil, onShowSettings: (() -> Void)? = nil) {
        self.viewModel = viewModel
        _isDrawerOpen = isDrawerOpen ?? .constant(false)
        self.onShowSettings = onShowSettings
        let context = PersistenceController.shared.container.mainContext
        _listViewModel = StateObject(wrappedValue: ConversationListViewModel(
            conversationService: ConversationService(modelContext: context)
        ))
    }

    var body: some View {
        VStack(spacing: 0) {
            // 顶部搜索框
            searchBar

            Divider()

            // 内容区域
            if listViewModel.filteredConversations().isEmpty {
                emptyState
            } else {
                conversationList
            }

            // 底部设置按钮
            settingsButton
        }
        .background(Color(.systemBackground))
        .onAppear {
            listViewModel.loadConversations()
        }
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)

            TextField("搜索对话...", text: $listViewModel.searchText)
                .textFieldStyle(.plain)

            if !listViewModel.searchText.isEmpty {
                Button {
                    listViewModel.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
    }

    private var conversationList: some View {
        VStack(spacing: 0) {
            // 标题栏
            HStack {
                Text("对话列表")
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color(.systemBackground))

            Divider()

            // 对话列表（左滑删除）
            List {
                ForEach(listViewModel.filteredConversations()) { conversation in
                    ConversationItemView(
                        conversation: conversation,
                        isSelected: conversation.id == viewModel.currentConversation?.id
                    ) {
                        viewModel.loadConversation(id: conversation.id)
                        withAnimation {
                            isDrawerOpen = false
                        }
                    }
                }
                .onDelete(perform: listViewModel.deleteConversations)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
    }

    private var settingsButton: some View {
        Button {
            onShowSettings?()
        } label: {
            HStack {
                Image(systemName: "gearshape")
                    .font(.system(size: 18))
                Text("设置")
                    .font(.body)
                Spacer()
            }
            .foregroundStyle(.primary)
            .padding()
            .background(Color(.systemBackground))
            .contentShape(Rectangle())
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("暂无对话")
                .font(.headline)
                .foregroundStyle(.primary)
            Text("开始一个新对话吧")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()
        }
        .padding(.top)
        .frame(maxWidth: .infinity)
        .background(Color(.systemBackground))
    }
}

struct ConversationItemView: View {
    let conversation: Conversation
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(conversation.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Spacer()

                    Text(conversation.updatedAt, style: .relative)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Text(conversation.lastMessage.isEmpty ? "暂无消息" : conversation.lastMessage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                HStack {
                    Image(systemName: "message")
                        .font(.caption2)
                    Text("\(conversation.messages.count)")
                        .font(.caption2)
                }
                .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(isSelected ? Color.black.opacity(0.08) : Color.clear)
    }
}

#Preview {
    @MainActor in
    @State var isDrawerOpen = true
    return ConversationDrawerView(
        viewModel: ChatViewModel(
            modelContext: PersistenceController.preview.container.mainContext
        ),
        isDrawerOpen: $isDrawerOpen
    )
}
