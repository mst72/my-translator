import SwiftUI

struct GrammarRulesPanel: View {
    let record: TranslationRecord

    var body: some View {
        let rules = record.grammarRules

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
