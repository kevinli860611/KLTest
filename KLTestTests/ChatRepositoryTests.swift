import SwiftData
import XCTest
@testable import KLTest

@MainActor
final class ChatRepositoryTests: XCTestCase {
    private var container: ModelContainer!
    private var repository: LocalChatRepository!

    override func setUpWithError() throws {
        container = try ModelContainer(
            for: ParticipantEntity.self,
            ChatRoomEntity.self,
            MessageEntity.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        repository = LocalChatRepository(modelContext: container.mainContext)
        try repository.seedIfNeeded()
    }

    override func tearDownWithError() throws {
        repository = nil
        container = nil
    }

    func testSendTextMessageStateTransitionsToDelivered() async throws {
        let room = try XCTUnwrap(try repository.fetchChatRooms().first)

        try repository.sendTextMessage("這是一則測試訊息", in: room.id)
        let immediateMessage = try repository.fetchMessages(in: room.id).last
        XCTAssertEqual(immediateMessage?.deliveryState, .sending)

        try await Task.sleep(for: .milliseconds(900))

        let finalMessage = try repository.fetchMessages(in: room.id).last
        XCTAssertEqual(finalMessage?.deliveryState, .delivered)
    }

    func testSendImageMessageSavesImagePath() throws {
        let room = try XCTUnwrap(try repository.fetchChatRooms().first)
        let imageData = Data([0xFF, 0xD8, 0xFF, 0xD9])

        try repository.sendImageMessage(imageData, in: room.id)

        let imageMessage = try XCTUnwrap(try repository.fetchMessages(in: room.id).last)
        XCTAssertEqual(imageMessage.contentType, .image)
        XCTAssertNotNil(imageMessage.imageRelativePath)

        if let imageRelativePath = imageMessage.imageRelativePath {
            XCTAssertTrue(FileManager.default.fileExists(atPath: ImageStorage.absolutePath(for: imageRelativePath)))
        }
    }

    func testAutoReplyIncrementsUnreadWhenRoomInactive() async throws {
        let room = try XCTUnwrap(try repository.fetchChatRooms().first)
        repository.setActiveRoom(nil)

        let unreadBefore = try repository.fetchChatRooms().first(where: { $0.id == room.id })?.unreadCount ?? 0

        try repository.simulateAutoReply(in: room.id)
        try await Task.sleep(for: .milliseconds(1400))

        let unreadAfter = try repository.fetchChatRooms().first(where: { $0.id == room.id })?.unreadCount ?? 0
        XCTAssertEqual(unreadAfter, unreadBefore + 1)
    }

    func testMarkRoomAsReadClearsUnread() async throws {
        let room = try XCTUnwrap(try repository.fetchChatRooms().first)
        repository.setActiveRoom(nil)

        try repository.simulateAutoReply(in: room.id)
        try await Task.sleep(for: .milliseconds(1400))

        try repository.markRoomAsRead(roomID: room.id)

        let refreshed = try repository.fetchChatRooms().first(where: { $0.id == room.id })
        XCTAssertEqual(refreshed?.unreadCount, 0)
    }

    func testDeleteChatRoomRemovesRoom() throws {
        let room = try XCTUnwrap(try repository.fetchChatRooms().first)

        try repository.deleteChatRoom(id: room.id)

        let ids = try repository.fetchChatRooms().map(\.id)
        XCTAssertFalse(ids.contains(room.id))
    }
}
