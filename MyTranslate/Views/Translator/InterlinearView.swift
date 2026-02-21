import SwiftUI
import SwiftData

struct InterlinearView: View {
    let record: TranslationRecord
    @Bindable var viewModel: TranslatorViewModel
    @Environment(\.modelContext) private var modelContext
    @State private var hoveredWord: String?

    var body: some View {
        ScrollView {
            if let words = record.interlinear, !words.isEmpty {
                FlowLayout(spacing: 4) {
                    ForEach(words) { word in
                        wordChip(word)
                    }
                }
                .padding()
            } else {
                ContentUnavailableView(
                    "No Interlinear Data",
                    systemImage: "text.word.spacing",
                    description: Text("Translate a sentence to see word-by-word breakdown")
                )
            }
        }
    }

    private func wordChip(_ word: InterlinearWord) -> some View {
        VStack(spacing: 2) {
            Text(word.source)
                .font(.system(.body, design: .serif))
                .fontWeight(.medium)
            Text(word.translation)
                .font(.caption)
                .foregroundStyle(.secondary)
            if let pos = word.partOfSpeech, !pos.isEmpty {
                Text(pos)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .italic()
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(hoveredWord == word.source ? Color.accentColor.opacity(0.15) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .strokeBorder(.separator, lineWidth: 0.5)
        )
        .onHover { isHovered in
            hoveredWord = isHovered ? word.source : nil
        }
        .contextMenu {
            Button("Add to Vocabulary") {
                viewModel.addToVocabulary(
                    word: word.source,
                    translation: word.translation,
                    context: record.sourceText,
                    modelContext: modelContext
                )
            }
            Button("Copy") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(word.source, forType: .string)
            }
        }
    }
}
