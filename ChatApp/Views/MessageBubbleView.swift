import SwiftUI
import UIKit

struct MessageBubbleView: View {
    let message: ChatMessageItem

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if message.isOutgoing {
                Spacer(minLength: 52)
            }

            VStack(alignment: message.isOutgoing ? .trailing : .leading, spacing: 4) {
                content

                if message.isOutgoing {
                    Text(message.deliveryState.displayText)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            if !message.isOutgoing {
                Spacer(minLength: 52)
            }
        }
        .padding(.horizontal, 12)
    }

    @ViewBuilder
    private var content: some View {
        switch message.contentType {
        case .text:
            Text(message.text ?? "")
                .font(.body)
                .foregroundStyle(message.isOutgoing ? .white : .primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(bubbleColor)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

        case .image:
            StoredChatImageView(relativePath: message.imageRelativePath)
        }
    }

    private var bubbleColor: Color {
        message.isOutgoing ? .blue : Color(uiColor: .secondarySystemBackground)
    }
}

private struct StoredChatImageView: View {
    let relativePath: String?

    var body: some View {
        Group {
            if let relativePath,
               let image = UIImage(contentsOfFile: ImageStorage.absolutePath(for: relativePath)) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 180, height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(uiColor: .secondarySystemBackground))
                    .frame(width: 180, height: 180)
                    .overlay {
                        Image(systemName: "photo")
                            .foregroundStyle(.secondary)
                    }
            }
        }
    }
}
