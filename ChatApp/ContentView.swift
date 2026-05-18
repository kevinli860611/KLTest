import SwiftData
import SwiftUI

@MainActor
struct ContentView: View {
    @StateObject private var viewModel: ChatListViewModel

    init(repository: any ChatRepository) {
        _viewModel = StateObject(wrappedValue: ChatListViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack {
            ChatListView(viewModel: viewModel)
        }
    }
}

@MainActor
private func makePreviewView() -> some View {
    let container = try! ModelContainer(
        for: ParticipantEntity.self,
        ChatRoomEntity.self,
        MessageEntity.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    let repository = LocalChatRepository(modelContext: container.mainContext)
    try? repository.seedIfNeeded()

    return ContentView(repository: repository)
        .modelContainer(container)
}

#Preview {
    makePreviewView()
}
