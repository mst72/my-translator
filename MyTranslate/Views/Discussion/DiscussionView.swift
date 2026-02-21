import SwiftUI
import SwiftData

struct DiscussionView: View {
    let record: TranslationRecord
    @Bindable var settingsVM: SettingsViewModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = DiscussionViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading) {
                    Text("Discussion")
                        .font(.headline)
                    Text("\"\(record.sourceText.prefix(50))...\"")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.escape)
            }
            .padding()

            Divider()

            // Messages
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.messages, id: \.createdAt) { message in
                            MessageBubbleView(message: message)
                                .id(message.createdAt)
                        }

                        if viewModel.isStreaming {
                            MessageBubbleView(
                                message: DiscussionMessage(role: "assistant", content: viewModel.streamingContent)
                            )
                            .id("streaming")
                        }
                    }
                    .padding()
                }
                .onChange(of: viewModel.messages.count) {
                    if let last = viewModel.messages.last {
                        proxy.scrollTo(last.createdAt, anchor: .bottom)
                    }
                }
                .onChange(of: viewModel.streamingContent) {
                    proxy.scrollTo("streaming", anchor: .bottom)
                }
            }

            if let error = viewModel.error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.horizontal)
            }

            Divider()

            // Input
            HStack {
                TextField("Ask about this translation...", text: $viewModel.inputText)
                    .textFieldStyle(.plain)
                    .onSubmit {
                        sendMessage()
                    }

                if viewModel.isStreaming {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Button {
                        sendMessage()
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.title2)
                    }
                    .buttonStyle(.borderless)
                    .disabled(viewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .padding()
        }
        .onAppear {
            viewModel.loadMessages(for: record)
        }
    }

    private func sendMessage() {
        let settings = settingsVM.getSettings(modelContext: modelContext)
        Task {
            await viewModel.sendMessage(
                record: record,
                settings: settings,
                modelContext: modelContext
            )
        }
    }
}
