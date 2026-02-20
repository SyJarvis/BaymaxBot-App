import Foundation

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var serverURL: String {
        didSet {
            UserDefaults.standard.set(serverURL, forKey: "serverURL")
        }
    }
    @Published var isTesting: Bool = false
    @Published var connectionSuccessful: Bool = false
    @Published var connectionStatusMessage: String?

    private var apiService: ChatAPIService

    init() {
        let savedURL = UserDefaults.standard.string(forKey: "serverURL") ?? "https://llm.taihua.site"
        self.apiService = ChatAPIService(baseURL: savedURL)
        self.serverURL = savedURL
    }

    func testConnection() async {
        isTesting = true
        connectionStatusMessage = nil
        connectionSuccessful = false

        // Update API service with new URL
        apiService = ChatAPIService(baseURL: serverURL)

        do {
            let response = try await apiService.healthCheck()
            connectionSuccessful = response.status == "healthy"
            connectionStatusMessage = connectionSuccessful ? "连接成功" : "服务器状态异常"
        } catch {
            connectionSuccessful = false
            connectionStatusMessage = "连接失败: \(error.localizedDescription)"
        }

        isTesting = false
    }

    func getAPIService() -> ChatAPIService {
        if apiService.baseURL != serverURL {
            apiService = ChatAPIService(baseURL: serverURL)
        }
        return apiService
    }
}
