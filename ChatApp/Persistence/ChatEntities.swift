import Foundation
import SwiftData

@Model
final class ParticipantEntity {
    @Attribute(.unique) var id: UUID
    var displayName: String
    var createdAt: Date

    init(id: UUID = UUID(), displayName: String, createdAt: Date = .now) {
        self.id = id
        self.displayName = displayName
        self.createdAt = createdAt
    }
}

@Model
final class ChatRoomEntity {
    @Attribute(.unique) var id: UUID
    var title: String
    var createdAt: Date
    var updatedAt: Date
    var unreadCount: Int
    var typingStateRaw: String

    @Relationship(deleteRule: .nullify) var localParticipant: ParticipantEntity?
    @Relationship(deleteRule: .nullify) var remoteParticipant: ParticipantEntity?
    @Relationship(deleteRule: .cascade, inverse: \MessageEntity.room) var messages: [MessageEntity]

    init(
        id: UUID = UUID(),
        title: String,
        localParticipant: ParticipantEntity,
        remoteParticipant: ParticipantEntity,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        unreadCount: Int = 0,
        typingState: TypingState = .none,
        messages: [MessageEntity] = []
    ) {
        self.id = id
        self.title = title
        self.localParticipant = localParticipant
        self.remoteParticipant = remoteParticipant
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.unreadCount = unreadCount
        self.typingStateRaw = typingState.rawValue
        self.messages = messages
    }

    var typingState: TypingState {
        get {
            TypingState(rawValue: typingStateRaw) ?? .none
        }
        set {
            typingStateRaw = newValue.rawValue
        }
    }
}

@Model
final class MessageEntity {
    @Attribute(.unique) var id: UUID
    var senderRoleRaw: String
    var contentTypeRaw: String
    var text: String?
    var imageRelativePath: String?
    var sentAt: Date
    var deliveryStateRaw: String

    @Relationship(deleteRule: .nullify) var room: ChatRoomEntity?

    init(
        id: UUID = UUID(),
        senderRole: MessageSenderRole,
        contentType: MessageContentType,
        text: String? = nil,
        imageRelativePath: String? = nil,
        sentAt: Date = .now,
        deliveryState: MessageDeliveryState = .sent,
        room: ChatRoomEntity? = nil
    ) {
        self.id = id
        self.senderRoleRaw = senderRole.rawValue
        self.contentTypeRaw = contentType.rawValue
        self.text = text
        self.imageRelativePath = imageRelativePath
        self.sentAt = sentAt
        self.deliveryStateRaw = deliveryState.rawValue
        self.room = room
    }

    var senderRole: MessageSenderRole {
        get {
            MessageSenderRole(rawValue: senderRoleRaw) ?? .remote
        }
        set {
            senderRoleRaw = newValue.rawValue
        }
    }

    var contentType: MessageContentType {
        get {
            MessageContentType(rawValue: contentTypeRaw) ?? .text
        }
        set {
            contentTypeRaw = newValue.rawValue
        }
    }

    var deliveryState: MessageDeliveryState {
        get {
            MessageDeliveryState(rawValue: deliveryStateRaw) ?? .sent
        }
        set {
            deliveryStateRaw = newValue.rawValue
        }
    }
}
