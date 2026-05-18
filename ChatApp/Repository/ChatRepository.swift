import Foundation

@MainActor
protocol ChatRepository: AnyObject {
    func fetchChatRooms() throws -> [ChatRoomSummary]
    func fetchMessages(in roomID: UUID) throws -> [ChatMessageItem]
    func sendTextMessage(_ text: String, in roomID: UUID) throws
    func sendImageMessage(_ imageData: Data, in roomID: UUID) throws
    func deleteChatRoom(id: UUID) throws
    func markRoomAsRead(roomID: UUID) throws
    func simulateAutoReply(in roomID: UUID) throws
    func seedIfNeeded() throws
    func setActiveRoom(_ roomID: UUID?)
}

enum ChatRepositoryError: LocalizedError {
    case roomNotFound
    case messageNotFound
    case emptyMessage

    var errorDescription: String? {
        switch self {
        case .roomNotFound:
            return "找不到聊天室"
        case .messageNotFound:
            return "找不到訊息"
        case .emptyMessage:
            return "訊息內容不可空白"
        }
    }
}

extension Notification.Name {
    static let chatRepositoryDidChange = Notification.Name("chatRepositoryDidChange")
}
