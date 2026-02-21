import SwiftUI

struct MessageBubbleView: View {
    let message: DiscussionMessage

    var body: some View {
        HStack {
            if message.isUser { Spacer(minLength: 60) }

            VStack(alignment: message.isUser ? .trailing : .leading, spacing: 4) {
                Text(message.isUser ? "You" : "AI Tutor")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)

                Text(LocalizedStringKey(message.content))
                    .textSelection(.enabled)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        message.isUser
                            ? Color.accentColor.opacity(0.15)
                            : Color.secondary.opacity(0.1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            if message.isAssistant { Spacer(minLength: 60) }
        }
    }
}
