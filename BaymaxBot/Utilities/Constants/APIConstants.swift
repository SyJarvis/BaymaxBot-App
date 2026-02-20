import Foundation

enum APIConstants {
    static let defaultBaseURL = "https://llm.taihua.site"
    static let chatStreamEndpoint = "/chat/stream"
    static let healthEndpoint = "/health"

    static let serverURLKey = "serverURL"
    static let connectionTimeout: TimeInterval = 120
    static let healthCheckTimeout: TimeInterval = 10
}

enum AppConstants {
    static let appName = "BaymaxBot"
    static let appVersion = "1.0.0"

    static let defaultConversationTitle = "新对话"
    static let maxTitlePreviewLength = 20
}
