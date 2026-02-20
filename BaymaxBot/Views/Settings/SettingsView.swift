import SwiftUI

struct SettingsView: View {
    @StateObject private var viewModel: SettingsViewModel

    @MainActor
    init() {
        _viewModel = StateObject(wrappedValue: SettingsViewModel())
    }

    var body: some View {
        Form {
            serverSection
            aboutSection
        }
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var serverSection: some View {
        Section("服务器配置") {
            HStack {
                Text("API 地址")
                    .frame(width: 80, alignment: .leading)
                TextField("https://llm.taihua.site", text: $viewModel.serverURL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }

            Button {
                Task {
                    await viewModel.testConnection()
                }
            } label: {
                HStack {
                    if viewModel.isTesting {
                        ProgressView()
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: viewModel.connectionSuccessful ? "checkmark.circle.fill" : "arrow.triangle.2.circlepath")
                    }
                    Text(viewModel.isTesting ? "测试中..." : "测试连接")
                }
            }
            .disabled(viewModel.isTesting)

            if let statusMessage = viewModel.connectionStatusMessage {
                HStack(spacing: 8) {
                    Image(systemName: viewModel.connectionSuccessful ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(viewModel.connectionSuccessful ? .black : .gray)
                    Text(statusMessage)
                        .font(.caption)
                        .foregroundStyle(viewModel.connectionSuccessful ? .black : .gray)
                }
            }
        }
    }

    private var aboutSection: some View {
        Section("关于") {
            HStack {
                Text("版本")
                Spacer()
                Text(AppConstants.appVersion)
                    .foregroundStyle(.secondary)
            }
            HStack {
                Text("应用")
                Spacer()
                Text(AppConstants.appName)
                    .foregroundStyle(.secondary)
            }
            HStack {
                Text("后端")
                Spacer()
                Text("BaymaxBot")
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
