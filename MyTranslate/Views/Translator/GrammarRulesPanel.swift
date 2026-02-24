import SwiftUI

struct GrammarRulesPanel: View {
    let record: TranslationRecord
    @State private var showTarget = false

    private var rules: [GrammarRule] {
        record.grammarRules.filter { $0.isTargetLanguage == showTarget }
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

            if rules.isEmpty {
                ContentUnavailableView(
                    "No Grammar Rules",
                    systemImage: "book",
                    description: Text("Translate a sentence to see relevant grammar rules")
                )
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(rules, id: \.title) { rule in
                            grammarCard(rule)
                        }
                    }
                    .padding()
                }
            }
        }
    }

    private func grammarCard(_ rule: GrammarRule) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(rule.title)
                .font(.headline)

            Text(rule.explanation)
                .font(.body)
                .foregroundStyle(.secondary)

            if !rule.examples.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Examples")
                        .font(.caption)
                        .fontWeight(.semibold)
                    Text(rule.examples)
                        .font(.callout)
                        .italic()
                }
            }

            if !rule.relatedWords.isEmpty {
                HStack {
                    Text("Related:")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                    Text(rule.relatedWords)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.background.secondary)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
