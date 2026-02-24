import SwiftUI
import SwiftData

struct MorphologyPanel: View {
    let record: TranslationRecord
    @State private var selectedEntry: MorphologyEntry?
    @State private var showTarget = false
    @Environment(\.modelContext) private var modelContext

    private var entries: [MorphologyEntry] {
        record.morphologyEntries
            .filter { $0.isTargetLanguage == showTarget }
            .sorted { $0.word < $1.word }
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Language", selection: $showTarget) {
                Text("Source").tag(false)
                Text("Translation").tag(true)
            }
            .pickerStyle(.segmented)
            .frame(width: 220)
            .padding(.vertical, 6)
            .onChange(of: showTarget) { selectedEntry = nil }

            if entries.isEmpty {
                ContentUnavailableView(
                    "No Morphology Data",
                    systemImage: "textformat.abc",
                    description: Text("Translate a sentence to see morphological analysis")
                )
            } else {
                HSplitView {
                    // Word list
                    List(entries, id: \.word, selection: $selectedEntry) { entry in
                        VStack(alignment: .leading) {
                            Text(entry.word)
                                .fontWeight(.medium)
                            Text(entry.partOfSpeech)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .tag(entry)
                    }
                    .frame(minWidth: 150, maxWidth: 250)

                    // Detail
                    if let entry = selectedEntry {
                        morphologyDetail(entry)
                    } else {
                        Text("Select a word to see details")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
        }
    }

    private func morphologyDetail(_ entry: MorphologyEntry) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Group {
                    detailRow("Word", entry.word)
                    detailRow("Lemma", entry.lemma)
                    detailRow("Part of Speech", entry.partOfSpeech)
                    if !entry.morphFeatures.isEmpty {
                        detailRow("Features", entry.morphFeatures)
                    }
                    if !entry.translation.isEmpty {
                        detailRow("Translation", entry.translation)
                    }
                    if !entry.notes.isEmpty {
                        detailRow("Notes", entry.notes)
                    }
                }

                Divider()

                Button("Add to Vocabulary") {
                    let card = VocabularyCard(
                        word: entry.word,
                        translation: entry.translation.isEmpty ? entry.lemma : entry.translation,
                        context: entry.isTargetLanguage ? record.translatedText : record.sourceText,
                        sourceLanguage: entry.isTargetLanguage ? record.targetLanguage : record.sourceLanguage,
                        targetLanguage: entry.isTargetLanguage ? record.sourceLanguage : record.targetLanguage
                    )
                    card.translationRecord = record
                    modelContext.insert(card)
                    try? modelContext.save()
                }
                .buttonStyle(.bordered)
            }
            .padding()
        }
        .frame(maxWidth: .infinity)
    }

    private func detailRow(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .textSelection(.enabled)
        }
    }
}
