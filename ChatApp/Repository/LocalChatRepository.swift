import Foundation
import SwiftData

@MainActor
final class LocalChatRepository: ChatRepository {
    private let modelContext: ModelContext
    private var activeRoomID: UUID?

    private let cannedReplies = [
        "收到，我晚點回你更詳細的內容。",
        "好啊，這個安排我可以。",
        "我看完了，等等跟你確認。",
        "沒問題，照這個方向走。",
        "讚，這樣很清楚！"
    ]

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func setActiveRoom(_ roomID: UUID?) {
        activeRoomID = roomID
    }

    func fetchChatRooms() throws -> [ChatRoomSummary] {
        let descriptor = FetchDescriptor<ChatRoomEntity>(
            sortBy: [SortDescriptor(\ChatRoomEntity.updatedAt, order: .reverse)]
        )
        let rooms = try modelContext.fetch(descriptor)

        return rooms.map { room in
            let sortedMessages = room.messages.sorted(by: { $0.sentAt < $1.sentAt })
            let lastMessage = sortedMessages.last
            return ChatRoomSummary(
                id: room.id,
                title: room.title,
                remoteDisplayName: room.remoteParticipant?.displayName ?? "對方",
                lastMessagePreview: lastMessagePreview(for: room, lastMessage: lastMessage),
                lastMessageAt: lastMessage?.sentAt ?? room.updatedAt,
                unreadCount: room.unreadCount,
                typingState: room.typingState
            )
        }
    }

    func fetchMessages(in roomID: UUID) throws -> [ChatMessageItem] {
        let room = try chatRoomEntity(for: roomID)
        return room.messages
            .sorted(by: { $0.sentAt < $1.sentAt })
            .map { mapMessage($0, roomID: room.id) }
    }

    func sendTextMessage(_ text: String, in roomID: UUID) throws {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw ChatRepositoryError.emptyMessage
        }

        let room = try chatRoomEntity(for: roomID)
        let message = MessageEntity(
            senderRole: .local,
            contentType: .text,
            text: trimmed,
            sentAt: .now,
            deliveryState: .sending
        )

        room.messages.append(message)
        room.updatedAt = message.sentAt
        room.typingState = .none

        try saveAndBroadcast()
        scheduleOutgoingStateUpdates(messageID: message.id)
    }

    func sendImageMessage(_ imageData: Data, in roomID: UUID) throws {
        let room = try chatRoomEntity(for: roomID)
        let path = try ImageStorage.saveImageData(imageData)

        let message = MessageEntity(
            senderRole: .local,
            contentType: .image,
            imageRelativePath: path,
            sentAt: .now,
            deliveryState: .sending
        )

        room.messages.append(message)
        room.updatedAt = message.sentAt
        room.typingState = .none

        try saveAndBroadcast()
        scheduleOutgoingStateUpdates(messageID: message.id)
    }

    func deleteChatRoom(id: UUID) throws {
        let room = try chatRoomEntity(for: id)
        let imagePaths = room.messages.compactMap(\MessageEntity.imageRelativePath)

        modelContext.delete(room)
        try saveAndBroadcast()

        for imagePath in imagePaths {
            try? ImageStorage.deleteImage(at: imagePath)
        }
    }

    func markRoomAsRead(roomID: UUID) throws {
        let room = try chatRoomEntity(for: roomID)
        room.unreadCount = 0
        room.typingState = .none

        for message in room.messages where message.senderRole == .remote {
            message.deliveryState = .read
        }

        try saveAndBroadcast()
    }

    func simulateAutoReply(in roomID: UUID) throws {
        let room = try chatRoomEntity(for: roomID)
        room.typingState = .remoteTyping
        try saveAndBroadcast()

        let reply = cannedReplies.randomElement() ?? "收到"

        Task { @MainActor [weak self] in
            guard let self else { return }

            try? await Task.sleep(for: .seconds(1.2))
            do {
                try self.insertAutoReply(text: reply, in: roomID)
            } catch {
                // Ignore transient failure if room was deleted before reply.
            }
        }
    }

    func seedIfNeeded() throws {
        let existingRooms = try modelContext.fetchCount(FetchDescriptor<ChatRoomEntity>())
        guard existingRooms == 0 else {
            return
        }

        let me = ParticipantEntity(displayName: "我")
        let xiaoMei = ParticipantEntity(displayName: "小美")
        let ahZhe = ParticipantEntity(displayName: "阿哲")

        let now = Date()

        let roomOne = ChatRoomEntity(
            title: "小美",
            localParticipant: me,
            remoteParticipant: xiaoMei,
            createdAt: now.addingTimeInterval(-3600),
            updatedAt: now.addingTimeInterval(-300),
            unreadCount: 1,
            typingState: .none
        )

        let roomOneMessages = [
            MessageEntity(
                senderRole: .remote,
                contentType: .text,
                text: "嗨！今天下班要不要一起吃飯？",
                sentAt: now.addingTimeInterval(-340),
                deliveryState: .read
            ),
            MessageEntity(
                senderRole: .local,
                contentType: .text,
                text: "可以，我六點半到。",
                sentAt: now.addingTimeInterval(-330),
                deliveryState: .read
            ),
            MessageEntity(
                senderRole: .remote,
                contentType: .text,
                text: "好，那我先訂位！",
                sentAt: now.addingTimeInterval(-300),
                deliveryState: .delivered
            )
        ]
        roomOne.messages.append(contentsOf: roomOneMessages)

        let roomTwo = ChatRoomEntity(
            title: "阿哲",
            localParticipant: me,
            remoteParticipant: ahZhe,
            createdAt: now.addingTimeInterval(-7200),
            updatedAt: now.addingTimeInterval(-1200),
            unreadCount: 0,
            typingState: .none
        )

        let roomTwoMessages = [
            MessageEntity(
                senderRole: .local,
                contentType: .text,
                text: "昨天的投影片我已經更新好。",
                sentAt: now.addingTimeInterval(-1500),
                deliveryState: .read
            ),
            MessageEntity(
                senderRole: .remote,
                contentType: .text,
                text: "太好了，明早我再補最後一頁。",
                sentAt: now.addingTimeInterval(-1200),
                deliveryState: .read
            )
        ]
        roomTwo.messages.append(contentsOf: roomTwoMessages)

        modelContext.insert(me)
        modelContext.insert(xiaoMei)
        modelContext.insert(ahZhe)
        modelContext.insert(roomOne)
        modelContext.insert(roomTwo)

        try saveAndBroadcast()
    }

    private func insertAutoReply(text: String, in roomID: UUID) throws {
        let room = try chatRoomEntity(for: roomID)
        room.typingState = .none

        markLatestOutgoingMessageAsRead(in: room)

        let incomingState: MessageDeliveryState = activeRoomID == roomID ? .read : .delivered
        let message = MessageEntity(
            senderRole: .remote,
            contentType: .text,
            text: text,
            sentAt: .now,
            deliveryState: incomingState
        )

        room.messages.append(message)
        room.updatedAt = message.sentAt

        if activeRoomID != roomID {
            room.unreadCount += 1
        }

        try saveAndBroadcast()
    }

    private func scheduleOutgoingStateUpdates(messageID: UUID) {
        Task { @MainActor [weak self] in
            guard let self else { return }

            try? await Task.sleep(for: .milliseconds(250))
            try? self.updateMessageState(messageID: messageID, newState: .sent)

            try? await Task.sleep(for: .milliseconds(450))
            try? self.updateMessageState(messageID: messageID, newState: .delivered)
        }
    }

    private func updateMessageState(messageID: UUID, newState: MessageDeliveryState) throws {
        let descriptor = FetchDescriptor<MessageEntity>(predicate: #Predicate { $0.id == messageID })
        guard let message = try modelContext.fetch(descriptor).first else {
            throw ChatRepositoryError.messageNotFound
        }

        if message.deliveryState == .read {
            return
        }

        message.deliveryState = newState
        try saveAndBroadcast()
    }

    private func markLatestOutgoingMessageAsRead(in room: ChatRoomEntity) {
        guard let latestOutgoing = room.messages
            .filter({ $0.senderRole == .local })
            .sorted(by: { $0.sentAt < $1.sentAt })
            .last
        else {
            return
        }

        latestOutgoing.deliveryState = .read
    }

    private func chatRoomEntity(for roomID: UUID) throws -> ChatRoomEntity {
        let descriptor = FetchDescriptor<ChatRoomEntity>(predicate: #Predicate { $0.id == roomID })
        guard let room = try modelContext.fetch(descriptor).first else {
            throw ChatRepositoryError.roomNotFound
        }
        return room
    }

    private func mapMessage(_ message: MessageEntity, roomID: UUID) -> ChatMessageItem {
        ChatMessageItem(
            id: message.id,
            roomID: roomID,
            senderRole: message.senderRole,
            contentType: message.contentType,
            text: message.text,
            imageRelativePath: message.imageRelativePath,
            sentAt: message.sentAt,
            deliveryState: message.deliveryState
        )
    }

    private func lastMessagePreview(for room: ChatRoomEntity, lastMessage: MessageEntity?) -> String {
        if room.typingState == .remoteTyping {
            return "對方正在輸入..."
        }

        guard let lastMessage else {
            return "尚無訊息"
        }

        switch lastMessage.contentType {
        case .text:
            return lastMessage.text ?? "尚無訊息"
        case .image:
            return "[圖片]"
        }
    }

    private func saveAndBroadcast() throws {
        if modelContext.hasChanges {
            try modelContext.save()
        }
        NotificationCenter.default.post(name: .chatRepositoryDidChange, object: nil)
    }
}
