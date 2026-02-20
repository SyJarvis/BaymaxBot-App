import SwiftUI
import PhotosUI

/// 技能项（仅 UI，后续可扩展）
private struct SkillItem: Identifiable {
    let id: String
    let title: String
    let icon: String
}

struct InputAreaView: View {
    @Binding var inputMessage: String
    let isLoading: Bool
    let onSend: () -> Void
    let onSendImage: (Data) -> Void
    let onSendFile: (URL) -> Void

    @FocusState private var isInputFocused: Bool
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var showingFilePicker = false
    @State private var showingImagePicker = false
    @State private var selectedSkillId: String?

    private static let skills: [SkillItem] = [
        SkillItem(id: "alarm", title: "设置闹钟", icon: "alarm")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            skillRow
                .padding(.top, 12)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(Color(.systemGray5).opacity(0.4))
                        .frame(height: 1)
                }
                .padding(.top, 1)

            HStack(alignment: .center, spacing: 8) {
                Menu {
                    Button {
                        showingImagePicker = true
                    } label: {
                        Label("图片", systemImage: "photo")
                    }
                    Button {
                        showingFilePicker = true
                    } label: {
                        Label("文件", systemImage: "doc")
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 32, height: 32)
                }

                TextField("输入消息...", text: $inputMessage)
                    .focused($isInputFocused)
                    .submitLabel(.send)
                    .onSubmit(sendIfNeeded)
                    .padding(.vertical, 6)

                Button(action: sendIfNeeded) {
                    ZStack {
                        if isLoading {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "arrow.up")
                                .fontWeight(.semibold)
                                .foregroundStyle(.white)
                                .font(.system(size: 14))
                        }
                    }
                    .frame(width: 32, height: 32)
                    .background(
                        inputMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isLoading
                        ? Color(.systemGray4)
                        : Color.black
                    )
                    .cornerRadius(16)
                }
                .disabled(inputMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(Color(.systemBackground))
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color(.separator), lineWidth: 0.5)
            )
        }
        .frame(maxWidth: UIScreen.main.bounds.width * 0.9)
        .padding(.horizontal, 8)
        .padding(.bottom, 16)
        .photosPicker(
            isPresented: $showingImagePicker,
            selection: $selectedPhotoItem,
            matching: .images
        )
        .onChange(of: selectedPhotoItem) { oldValue, newValue in
            Task {
                if let data = try? await newValue?.loadTransferable(type: Data.self) {
                    onSendImage(data)
                }
            }
        }
        .fileImporter(
            isPresented: $showingFilePicker,
            allowedContentTypes: [.item],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    onSendFile(url)
                }
            case .failure(let error):
                print("File import error: \(error)")
            }
        }
    }

    private func sendIfNeeded() {
        guard !inputMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        isInputFocused = false
        onSend()
    }

    private var skillRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Self.skills) { skill in
                    Button {
                        selectedSkillId = selectedSkillId == skill.id ? nil : skill.id
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: skill.icon)
                                .font(.system(size: 12))
                            Text(skill.title)
                                .font(.subheadline)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            selectedSkillId == skill.id
                            ? Color(.systemGray4)
                            : Color(.systemGray6)
                        )
                        .foregroundStyle(.primary)
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color(.systemGray5).opacity(0.5), lineWidth: 0.5)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 2)
        }
        .frame(height: 40)
    }
}

#Preview {
    InputAreaView(
        inputMessage: .constant(""),
        isLoading: false,
        onSend: { print("Send") },
        onSendImage: { _ in print("Send Image") },
        onSendFile: { _ in print("Send File") }
    )
}
