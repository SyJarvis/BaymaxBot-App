import Foundation

final class SSEHandler {
    func handleSSEStream(
        url: URL,
        message: String,
        conversationId: String,
        imageData: Data? = nil,
        fileData: Data? = nil
    ) async throws -> AsyncStream<StreamChunk> {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 120

        // If we have image or file data, use multipart/form-data
        if let attachmentData = imageData ?? fileData {
            let boundary = "Boundary-\(UUID().uuidString)"
            request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

            var body = Data()

            // Add content field
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"content\"\r\n\r\n".data(using: .utf8)!)
            body.append("\(message)\r\n".data(using: .utf8)!)

            // Add chat_id field
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"chat_id\"\r\n\r\n".data(using: .utf8)!)
            body.append("\(conversationId)\r\n".data(using: .utf8)!)

            // Add session_id field
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"session_id\"\r\n\r\n".data(using: .utf8)!)
            body.append("\(conversationId)\r\n".data(using: .utf8)!)

            // Add image or file（根据传入的是 image 还是 file 决定字段名，数据用 attachmentData）
            if imageData != nil {
                body.append("--\(boundary)\r\n".data(using: .utf8)!)
                body.append("Content-Disposition: form-data; name=\"image\"; filename=\"image.jpg\"\r\n".data(using: .utf8)!)
                body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
                body.append(attachmentData)
                body.append("\r\n".data(using: .utf8)!)
            } else if fileData != nil {
                body.append("--\(boundary)\r\n".data(using: .utf8)!)
                body.append("Content-Disposition: form-data; name=\"file\"; filename=\"file.bin\"\r\n".data(using: .utf8)!)
                body.append("Content-Type: application/octet-stream\r\n\r\n".data(using: .utf8)!)
                body.append(attachmentData)
                body.append("\r\n".data(using: .utf8)!)
            }

            body.append("--\(boundary)--\r\n".data(using: .utf8)!)
            request.httpBody = body
        } else {
            // Regular JSON request
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")

            let requestBody: [String: Any] = [
                "content": message,
                "chat_id": conversationId,
                "session_id": conversationId
            ]
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        }

        return AsyncStream<StreamChunk> { continuation in
            let task = Task.detached {
                do {
                    let (bytes, response) = try await URLSession.shared.bytes(for: request)

                    guard let httpResponse = response as? HTTPURLResponse,
                        httpResponse.statusCode == 200 else {
                        await continuation.yield(StreamChunk(
                            content: "",
                            status: .error,
                            error: "HTTP \(response.description)"
                        ))
                        await continuation.finish()
                        return
                    }

                    for try await line in bytes.lines {
                        if line.hasPrefix("data: ") {
                            let jsonString = String(line.dropFirst(6))
                            if let data = jsonString.data(using: .utf8) {
                                do {
                                    let streamData = try JSONDecoder().decode(StreamData.self, from: data)

                                    let chunk = StreamChunk(
                                        content: streamData.content ?? "",
                                        status: StreamStatus(rawValue: streamData.status) ?? .error,
                                        error: streamData.error
                                    )

                                    await continuation.yield(chunk)

                                    if streamData.status == "done" || streamData.status == "error" {
                                        await continuation.finish()
                                        return
                                    }
                                } catch {
                                    // If parsing fails, yield error chunk
                                    await continuation.yield(StreamChunk(
                                        content: "",
                                        status: .error,
                                        error: "Failed to parse response: \(error.localizedDescription)"
                                    ))
                                }
                            }
                        }
                    }
                    await continuation.finish()
                } catch {
                    await continuation.yield(StreamChunk(
                        content: "",
                        status: .error,
                        error: "Network error: \(error.localizedDescription)"
                    ))
                    await continuation.finish()
                }
            }

            continuation.onTermination = { @Sendable _ in
                task.cancel()
            }
        }
    }
}

enum APIError: Error, LocalizedError {
    case invalidURL
    case networkError(Error)
    case serverError(String)
    case decodingError(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "无效的 API 地址"
        case .networkError(let error):
            return "网络错误: \(error.localizedDescription)"
        case .serverError(let message):
            return "服务器错误: \(message)"
        case .decodingError(let error):
            return "数据解析错误: \(error.localizedDescription)"
        }
    }
}
