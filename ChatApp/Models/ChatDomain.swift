import Foundation

enum MessageSenderRole: String, Codable {
    case local
    case remote
}

enum MessageContentType: String, Codable {
    case text
    case image
}

enum MessageDeliveryState: String, Codable {
    case sending
    case sent
    case delivered
    case read

    var displayText: String {
        switch self {
        case .sending:
            return "傳送中"
        case .sent:
            return "已送出"
        case .delivered:
            return "已送達"
        case .read:
            return "已讀"
        }
    }
}

enum TypingState: String, Codable {
    case none
    case remoteTyping
}

struct ChatRoomSummary: Identifiable, Hashable {
    let id: UUID
    let title: String
    let remoteDisplayName: String
    let lastMessagePreview: String
    let lastMessageAt: Date
    let unreadCount: Int
    let typingState: TypingState
}

struct ChatMessageItem: Identifiable, Hashable {
    let id: UUID
    let roomID: UUID
    let senderRole: MessageSenderRole
    let contentType: MessageContentType
    let text: String?
    let imageRelativePath: String?
    let sentAt: Date
    let deliveryState: MessageDeliveryState

    var isOutgoing: Bool {
        senderRole == .local
    }
}
