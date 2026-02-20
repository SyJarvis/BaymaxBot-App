import SwiftUI
import SwiftData
import UIKit

struct ChatView: View {
    @StateObject private var viewModel: ChatViewModel
    @Environment(\.modelContext) private var modelContext
    @State private var isDrawerOpen = false
    @State private var showingSettings = false
    @State private var dragOffset: CGFloat = 0

    @MainActor
    init(modelContext: ModelContext) {
        _viewModel = StateObject(wrappedValue: ChatViewModel(modelContext: modelContext))
    }

    private let drawerWidth: CGFloat = 2 / 3

    var body: some View {
        NavigationStack {
            ZStack(alignment: .leading) {
                // 主内容区（聊天界面）
                mainContent
                    .offset(x: isDrawerOpen ? UIScreen.main.bounds.width * drawerWidth : 0)
                    .scaleEffect(isDrawerOpen ? 0.9 : 1)
                    .animation(.spring(response: 0.3, dampingFraction: 0.8), value: isDrawerOpen)
                    .overlay {
                        if isDrawerOpen {
                            Color.black.opacity(0.3)
                                .onTapGesture {
                                    withAnimation {
                                        isDrawerOpen = false
                                    }
                                }
                                .transition(.opacity)
                        }
                    }

                // 侧边抽屉
                ConversationDrawerView(
                    viewModel: viewModel,
                    isDrawerOpen: $isDrawerOpen,
                    onShowSettings: {
                        showingSettings = true
                    }
                )
                .frame(width: UIScreen.main.bounds.width * drawerWidth)
                .offset(x: isDrawerOpen ? 0 : -UIScreen.main.bounds.width * drawerWidth)
                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: isDrawerOpen)
            }
            .navigationDestination(isPresented: $showingSettings) {
                SettingsView()
            }
            .alert("错误", isPresented: .constant(viewModel.errorMessage != nil)) {
                Button("确定") {
                    viewModel.errorMessage = nil
                }
            } message: {
                if let error = viewModel.errorMessage {
                    Text(error)
                }
            }
            .onAppear {
                viewModel.loadLatestConversation()
            }
        }
    }

    private var inputArea: some View {
        InputAreaView(
            inputMessage: $viewModel.inputMessage,
            isLoading: viewModel.isLoading,
            onSend: {
                Task {
                    await viewModel.sendMessage()
                }
            },
            onSendImage: { imageData in
                Task {
                    await viewModel.sendImage(data: imageData)
                }
            },
            onSendFile: { fileURL in
                Task {
                    await viewModel.sendFile(url: fileURL)
                }
            }
        )
        .background(Color(.systemBackground))
    }

    private var mainContent: some View {
        VStack(spacing: 0) {
            header

            Group {
                if viewModel.messages.isEmpty {
                    centeredEmptyState
                } else {
                    chatContent
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            inputArea
        }
        .navigationTitle("BaymaxBot")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(true)
    }

    private var header: some View {
        HStack {
            Button {
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                withAnimation {
                    isDrawerOpen.toggle()
                }
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.title3)
                    .foregroundStyle(.primary)
            }

            Spacer()

            VStack(spacing: 2) {
                Text("BaymaxBot")
                    .font(.headline)
                    .foregroundStyle(.primary)

                if let conversation = viewModel.currentConversation {
                    Text(conversation.title)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Button {
                viewModel.createNewConversation()
            } label: {
                Image(systemName: "square.and.pencil")
                    .font(.title3)
                    .foregroundStyle(.primary)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .overlay(alignment: .bottom) {
            Divider()
        }
    }

    private var centeredEmptyState: some View {
        VStack(spacing: 28) {
            Circle()
                .fill(.black)
                .frame(width: 72, height: 72)
                .overlay {
                    Image(systemName: "bubble.left.and.bubble.right")
                        .font(.system(size: 32))
                        .foregroundStyle(.white)
                        .fontWeight(.light)
                }

            Text("今天我能帮您什么?")
                .font(.title2)
                .foregroundStyle(.primary)

        }
        .padding(.top, 44)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .simultaneousGesture(
            TapGesture().onEnded { _ in
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            }
        )
        .background(Color(.systemBackground))
    }

    private var chatContent: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 16) {
                    ForEach(viewModel.messages) { message in
                        MessageBubbleView(message: message)
                            .id(message.id)
                    }

                    if viewModel.isLoading {
                        HStack(spacing: 12) {
                            ProgressView()
                                .tint(.primary)
                            Text("思考中...")
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18)
                                .stroke(Color(.separator), lineWidth: 1)
                        )
                        .id("loading")
                    }

                    Color.clear.frame(height: 1).id("bottom")
                }
                .padding()
            }
            .scrollDismissesKeyboard(.immediately)
            .simultaneousGesture(
                TapGesture().onEnded {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            )
            .onChange(of: viewModel.messages.count) { _, _ in
                scrollToBottom(proxy: proxy, animated: true)
            }
            .onChange(of: viewModel.messages.last?.content ?? "") { _, _ in
                scrollToBottom(proxy: proxy, animated: false)
            }
        }
        .background(Color(.systemBackground))
    }

    private func scrollToBottom(proxy: ScrollViewProxy, animated: Bool) {
        if animated {
            withAnimation(.easeOut(duration: 0.2)) {
                proxy.scrollTo("bottom", anchor: .bottom)
            }
        } else {
            proxy.scrollTo("bottom", anchor: .bottom)
        }
    }
}

struct SuggestionButton: View {
    let text: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(.secondary.opacity(0.8))
                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Color(.systemGray6).opacity(0.6))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color(.systemGray5).opacity(0.6), lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    @MainActor in
    ChatView(modelContext: PersistenceController.preview.container.mainContext)
}
