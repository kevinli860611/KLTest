import Combine
import Foundation

@MainActor
final class ChatListViewModel: ObservableObject {
    @Published private(set) var rooms: [ChatRoomSummary] = []
    @Published var errorMessage: String?

    private let repository: any ChatRepository
    private var changeObserver: NSObjectProtocol?

    init(repository: any ChatRepository) {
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

    func reload() {
        do {
            rooms = try repository.fetchChatRooms()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteRooms(at offsets: IndexSet) {
        let ids = offsets.map { rooms[$0].id }

        for roomID in ids {
            do {
                try repository.deleteChatRoom(id: roomID)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func makeDetailViewModel(for room: ChatRoomSummary) -> ChatDetailViewModel {
        ChatDetailViewModel(room: room, repository: repository)
    }
}
