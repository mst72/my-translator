import SwiftUI
import SwiftData

struct VocabularyListView: View {
    @Bindable var viewModel: VocabularyViewModel
    @Environment(\.modelContext) private var modelContext
    @State private var showSession = false

    var body: some View {
        VStack(spacing: 0) {
            // Header stats
            HStack {
                StatBadge(label: "Total", value: "\(viewModel.totalCards)")
                StatBadge(label: "Due", value: "\(viewModel.dueCount)", highlight: viewModel.dueCount > 0)
                StatBadge(label: "Reviewed Today", value: "\(viewModel.todayReviewCount)")
                Spacer()
                Button("Start Review") {
                    viewModel.startSession()
                    showSession = true
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.dueCount == 0)
            }
            .padding()

            Divider()

            // Card list
            if viewModel.allCards.isEmpty {
                ContentUnavailableView(
                    "No Vocabulary Cards",
                    systemImage: "rectangle.stack",
                    description: Text("Add words from translations to start building your vocabulary")
                )
            } else {
                List {
                    ForEach(viewModel.allCards, id: \.word) { card in
                        VocabularyCardRow(card: card)
                            .contextMenu {
                                Button("Delete", role: .destructive) {
                                    viewModel.deleteCard(card, modelContext: modelContext)
                                }
                            }
                    }
                }
            }
        }
        .onAppear {
            viewModel.loadCards(modelContext: modelContext)
        }
        .sheet(isPresented: $showSession) {
            FlashcardSessionView(viewModel: viewModel)
                .frame(minWidth: 500, minHeight: 400)
        }
    }
}

struct VocabularyCardRow: View {
    let card: VocabularyCard

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(card.word)
                    .fontWeight(.medium)
                Text(card.translation)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(card.stateDescription)
                    .font(.caption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(stateColor.opacity(0.15))
                    .clipShape(Capsule())

                if card.isDue {
                    Text("Due now")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                } else {
                    Text("Due \(card.due, style: .relative)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var stateColor: Color {
        switch card.fsrsState {
        case 0: return .blue
        case 1: return .orange
        case 2: return .green
        case 3: return .red
        default: return .gray
        }
    }
}

struct StatBadge: View {
    let label: String
    let value: String
    var highlight: Bool = false

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundStyle(highlight ? .orange : .primary)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
    }
}
