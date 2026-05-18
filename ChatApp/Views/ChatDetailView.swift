import PhotosUI
import SwiftUI

struct ChatDetailView: View {
    @ObservedObject var viewModel: ChatDetailViewModel
    @State private var selectedPhotoItem: PhotosPickerItem?

    var body: some View {
        VStack(spacing: 0) {
            messageList
            composer
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(.ultraThinMaterial)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(viewModel.roomTitle)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            viewModel.onAppear()
        }
        .onDisappear {
            viewModel.onDisappear()
        }
        .onChange(of: selectedPhotoItem) { _, item in
            guard let item else { return }
            loadPhotoData(from: item)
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

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    ForEach(viewModel.messages) { message in
                        MessageBubbleView(message: message)
                            .id(message.id)
                    }

                    if viewModel.typingState == .remoteTyping {
                        HStack {
                            Text("對方正在輸入...")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color(uiColor: .secondarySystemBackground))
                                .clipShape(Capsule())
                            Spacer()
                        }
                        .padding(.horizontal, 12)
                    }
                }
                .padding(.vertical, 12)
            }
            .onChange(of: viewModel.messages.count, initial: true) { _, _ in
                guard let lastID = viewModel.messages.last?.id else { return }
                withAnimation(.easeOut(duration: 0.2)) {
                    proxy.scrollTo(lastID, anchor: .bottom)
                }
            }
        }
    }

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 10) {
            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                Image(systemName: "photo.on.rectangle")
                    .font(.title3)
                    .foregroundStyle(.blue)
            }

            TextField("輸入訊息...", text: $viewModel.draftText, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(1...4)

            Button {
                viewModel.sendText()
            } label: {
                Image(systemName: "paperplane.fill")
                    .font(.title3)
                    .foregroundStyle(viewModel.canSendText ? .blue : .gray)
            }
            .disabled(!viewModel.canSendText)
        }
    }

    private func loadPhotoData(from item: PhotosPickerItem) {
        Task {
            defer {
                selectedPhotoItem = nil
            }

            do {
                if let data = try await item.loadTransferable(type: Data.self) {
                    await MainActor.run {
                        viewModel.sendImageData(data)
                    }
                } else {
                    await MainActor.run {
                        viewModel.errorMessage = "無法讀取選取的圖片"
                    }
                }
            } catch {
                await MainActor.run {
                    viewModel.errorMessage = "讀取圖片失敗：\(error.localizedDescription)"
                }
            }
        }
    }
}
