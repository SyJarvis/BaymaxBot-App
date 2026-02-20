import Foundation

// MARK: - Stream Response Models

struct StreamChunk {
    let content: String
    let status: StreamStatus
    let error: String?
}

enum StreamStatus: String {
    case streaming
    case done
    case error
}

struct StreamData: Decodable {
    let status: String
    let content: String?
    let error: String?
    let chatId: String?

    enum CodingKeys: String, CodingKey {
        case status, content, error, chat_id
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.status = try container.decode(String.self, forKey: .status)
        self.content = try? container.decodeIfPresent(String.self, forKey: .content)
        self.error = try? container.decodeIfPresent(String.self, forKey: .error)
        self.chatId = try? container.decodeIfPresent(String.self, forKey: .chat_id)
    }
}

// MARK: - Health Check Response

struct HealthResponse: Decodable {
    let status: String
    let channel: String?
    let bus: BusStatus?
    let pendingRequests: Int?

    enum CodingKeys: String, CodingKey {
        case status, channel, bus, pending_requests
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.status = try container.decode(String.self, forKey: .status)
        self.channel = try? container.decodeIfPresent(String.self, forKey: .channel)
        self.bus = try? container.decodeIfPresent(BusStatus.self, forKey: .bus)
        self.pendingRequests = try? container.decodeIfPresent(Int.self, forKey: .pending_requests)
    }

    struct BusStatus: Decodable {
        let inbound: Int?
        let outbound: Int?

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            self.inbound = try? container.decodeIfPresent(Int.self, forKey: .inbound)
            self.outbound = try? container.decodeIfPresent(Int.self, forKey: .outbound)
        }

        enum CodingKeys: String, CodingKey {
            case inbound, outbound
        }
    }
}
