import SwiftData
import SwiftUI

@main
@MainActor
struct KLTestApp: App {
    private let modelContainer: ModelContainer
    private let repository: LocalChatRepository

    init() {
        do {
            modelContainer = try ModelContainer(
                for: ParticipantEntity.self,
                ChatRoomEntity.self,
                MessageEntity.self
            )
            repository = LocalChatRepository(modelContext: modelContainer.mainContext)
            try repository.seedIfNeeded()
        } catch {
            fatalError("資料初始化失敗：\(error.localizedDescription)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView(repository: repository)
        }
        .modelContainer(modelContainer)
    }
}
