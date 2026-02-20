import Foundation

final class ChatAPIService {
    private(set) var baseURL: String
    private let sseHandler = SSEHandler()

    init(baseURL: String = "https://llm.taihua.site") {
        self.baseURL = baseURL
    }

    func updateBaseURL(_ url: String) {
        self.baseURL = url
    }

    func streamChat(
        message: String,
        conversationId: String
    ) async throws -> AsyncStream<StreamChunk> {
        guard let url = URL(string: "\(baseURL)/chat/stream") else {
            throw APIError.invalidURL
        }

        return try await sseHandler.handleSSEStream(
            url: url,
            message: message,
            conversationId: conversationId
        )
    }

    func streamChat(
        message: String,
        conversationId: String,
        imageData: Data? = nil,
        fileData: Data? = nil
    ) async throws -> AsyncStream<StreamChunk> {
        guard let url = URL(string: "\(baseURL)/chat/stream") else {
            throw APIError.invalidURL
        }

        return try await sseHandler.handleSSEStream(
            url: url,
            message: message,
            conversationId: conversationId,
            imageData: imageData,
            fileData: fileData
        )
    }

    func healthCheck() async throws -> HealthResponse {
        guard let url = URL(string: "\(baseURL)/health") else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 10

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.serverError("Invalid response")
        }

        guard httpResponse.statusCode == 200 else {
            throw APIError.serverError("HTTP \(httpResponse.statusCode)")
        }

        do {
            return try JSONDecoder().decode(HealthResponse.self, from: data)
        } catch {
            throw APIError.decodingError(error)
        }
    }
}
