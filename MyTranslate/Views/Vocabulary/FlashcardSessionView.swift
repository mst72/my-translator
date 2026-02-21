import SwiftUI
import SwiftData

struct FlashcardSessionView: View {
    @Bindable var viewModel: VocabularyViewModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Review Session")
                    .font(.headline)
                Spacer()
                Text("\(viewModel.currentCardIndex + 1) / \(viewModel.dueCards.count)")
                    .foregroundStyle(.secondary)
                Button("Close") { dismiss() }
                    .keyboardShortcut(.escape)
            }
            .padding()

            Divider()

            if viewModel.sessionComplete {
                sessionCompleteView
            } else if let card = viewModel.currentCard {
                flashcardView(card)
            }
        }
    }

    private func flashcardView(_ card: VocabularyCard) -> some View {
        VStack(spacing: 24) {
            Spacer()

            // Card
            VStack(spacing: 16) {
                Text(card.word)
                    .font(.system(.title, design: .serif))
                    .fontWeight(.bold)

                if !card.context.isEmpty {
                    Text(card.context)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                if viewModel.isFlipped {
                    Divider()
                        .frame(width: 100)

                    Text(card.translation)
                        .font(.title2)
                        .foregroundStyle(.tint)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(32)
            .frame(maxWidth: 400)
            .background(.background.secondary)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(radius: 2)
            .onTapGesture {
                withAnimation(.easeInOut(duration: 0.3)) {
                    viewModel.flipCard()
                }
            }

            Spacer()

            // Actions
            if viewModel.isFlipped {
                ratingButtons(card)
            } else {
                Button("Show Answer") {
                    withAnimation {
                        viewModel.flipCard()
                    }
                }
                .buttonStyle(.bordered)
                .keyboardShortcut(.space, modifiers: [])
            }

            // TTS
            HStack {
                Button {
                    TTSService.shared.speak(text: card.word, languageCode: card.sourceLanguage)
                } label: {
                    Image(systemName: "speaker.wave.2")
                    Text("Source")
                }
                .buttonStyle(.borderless)

                if viewModel.isFlipped {
                    Button {
                        TTSService.shared.speak(text: card.translation, languageCode: card.targetLanguage)
                    } label: {
                        Image(systemName: "speaker.wave.2")
                        Text("Translation")
                    }
                    .buttonStyle(.borderless)
                }
            }
            .padding(.bottom)
        }
    }

    private func ratingButtons(_ card: VocabularyCard) -> some View {
        let previews = viewModel.previewDueDates(for: card)
        return HStack(spacing: 16) {
            ratingButton(rating: 1, label: "Again", color: .red, due: previews[1])
            ratingButton(rating: 2, label: "Hard", color: .orange, due: previews[2])
            ratingButton(rating: 3, label: "Good", color: .green, due: previews[3])
            ratingButton(rating: 4, label: "Easy", color: .blue, due: previews[4])
        }
        .padding(.horizontal)
    }

    private func ratingButton(rating: Int, label: String, color: Color, due: Date?) -> some View {
        Button {
            withAnimation {
                viewModel.rateCard(rating, modelContext: modelContext)
            }
        } label: {
            VStack(spacing: 4) {
                Text(label)
                    .fontWeight(.medium)
                if let due {
                    Text(due, style: .relative)
                        .font(.caption2)
                }
            }
            .frame(minWidth: 70)
        }
        .buttonStyle(.bordered)
        .tint(color)
        .keyboardShortcut(KeyEquivalent(Character("\(rating)")), modifiers: [])
    }

    private var sessionCompleteView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 64))
                .foregroundStyle(.green)
            Text("Session Complete!")
                .font(.title2)
                .fontWeight(.semibold)
            Text("You reviewed \(viewModel.dueCards.count) cards")
                .foregroundStyle(.secondary)
            Button("Done") { dismiss() }
                .buttonStyle(.borderedProminent)
            Spacer()
        }
    }
}
