import SwiftUI

struct ChatListView: View {
    @ObservedObject var viewModel: ChatListViewModel

    var body: some View {
        List {
            ForEach(viewModel.rooms) { room in
                NavigationLink {
                    ChatDetailView(viewModel: viewModel.makeDetailViewModel(for: room))
                } label: {
                    ChatRoomRowView(room: room)
                }
            }
            .onDelete(perform: viewModel.deleteRooms)
        }
        .listStyle(.plain)
        .navigationTitle("聊天室")
        .refreshable {
            viewModel.reload()
        }
        .alert(
            "發生錯誤",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { isPresented in
                    if !isPresented {
                        viewModel.errorMessage = nil
                    }
                }
            )
        ) {
            Button("確定", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }
}

private struct ChatRoomRowView: View {
    let room: ChatRoomSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(room.title)
                    .font(.headline)

                Spacer()

                Text(room.lastMessageAt.formatted(date: .omitted, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                if room.typingState == .remoteTyping {
                    Text("對方正在輸入...")
                        .font(.subheadline)
                        .foregroundStyle(.blue)
                } else {
                    Text(room.lastMessagePreview)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                if room.unreadCount > 0 {
                    Text("\(room.unreadCount)")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.blue))
                }
            }
        }
        .padding(.vertical, 4)
    }
}
