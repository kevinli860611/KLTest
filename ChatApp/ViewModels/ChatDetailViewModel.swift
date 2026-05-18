import Combine
import Foundation

@MainActor
final class ChatDetailViewModel: ObservableObject {
    @Published private(set) var messages: [ChatMessageItem] = []
    @Published private(set) var typingState: TypingState = .none
    @Published var draftText = ""
    @Published var errorMessage: String?

    let roomID: UUID
    let roomTitle: String
    let remoteName: String

    private let repository: any ChatRepository
    private var changeObserver: NSObjectProtocol?

    init(room: ChatRoomSummary, repository: any ChatRepository) {
        self.roomID = room.id
        self.roomTitle = room.title
        self.remoteName = room.remoteDisplayName
        self.typingState = room.typingState
        self.repository = repository

        changeObserver = NotificationCenter.default.addObserver(
            forName: .chatRepositoryDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.reload()
            }
        }

        reload()
    }

    deinit {
        if let changeObserver {
            NotificationCenter.default.removeObserver(changeObserver)
        }
    }

    var canSendText: Bool {
        !draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func onAppear() {
        repository.setActiveRoom(roomID)
        do {
            try repository.markRoomAsRead(roomID: roomID)
        } catch {
            errorMessage = error.localizedDescription
        }
        reload()
    }

    func onDisappear() {
        repository.setActiveRoom(nil)
    }

    func reload() {
        do {
            messages = try repository.fetchMessages(in: roomID)
            typingState = try repository
                .fetchChatRooms()
                .first(where: { $0.id == roomID })?
                .typingState ?? .none
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func sendText() {
        let text = draftText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        draftText = ""

        do {
            try repository.sendTextMessage(text, in: roomID)
            try repository.simulateAutoReply(in: roomID)
        } catch {
            errorMessage = error.localizedDescription
            draftText = text
        }
    }

    func sendImageData(_ imageData: Data) {
        do {
            try repository.sendImageMessage(imageData, in: roomID)
            try repository.simulateAutoReply(in: roomID)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
