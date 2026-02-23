import SwiftUI
import SwiftData

struct ExerciseSessionView: View {
    @Bindable var viewModel: ExerciseViewModel
    @Bindable var settingsVM: SettingsViewModel
    @Bindable var vocabularyVM: VocabularyViewModel
    @Environment(\.modelContext) private var modelContext
    @State private var wordsInput = ""

    var body: some View {
        VStack(spacing: 0) {
            if viewModel.isInSession {
                sessionContent
            } else if viewModel.sessionComplete {
                sessionResults
            } else {
                setupView
            }
        }
    }

    private var setupView: some View {
        VStack(spacing: 16) {
            Spacer()

            Image(systemName: "brain.head.profile")
                .font(.system(size: 48))
                .foregroundStyle(.tint)

            Text("AI Exercises")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Enter words to practice, or generate exercises from your vocabulary")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 400)

            TextField("Words (comma separated)", text: $wordsInput)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 400)

            HStack(spacing: 12) {
                Button("Generate from Vocabulary") {
                    vocabularyVM.loadCards(modelContext: modelContext)
                    let cards = Array(vocabularyVM.dueCards.prefix(5))
                    if !cards.isEmpty {
                        generateExercises(cards: cards)
                    } else {
                        viewModel.error = "No due vocabulary cards. Add words from the Translator tab first."
                    }
                }
                .buttonStyle(.bordered)
                .disabled(viewModel.isGenerating)

                Button("Generate") {
                    let words = wordsInput.split(separator: ",").map {
                        $0.trimmingCharacters(in: .whitespaces)
                    }
                    guard !words.isEmpty else { return }
                    let manualCards = words.map { word in
                        VocabularyCard(word: word, translation: word)
                    }
                    generateExercises(cards: manualCards)
                }
                .buttonStyle(.borderedProminent)
                .disabled(wordsInput.isEmpty || viewModel.isGenerating)
            }

            if viewModel.isGenerating {
                ProgressView("Generating exercises...")
            }

            if let error = viewModel.error {
                Text(error)
                    .foregroundStyle(.red)
                    .font(.caption)
            }

            Spacer()
        }
        .padding()
    }

    @ViewBuilder
    private var sessionContent: some View {
        if let exercise = viewModel.currentExercise {
            VStack {
                // Progress
                ProgressView(value: viewModel.progress)
                    .padding(.horizontal)
                    .padding(.top, 8)

                Text("Exercise \(viewModel.currentIndex + 1) of \(viewModel.exercises.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)

                Spacer()

                switch exercise.exerciseType {
                case .fillInBlank:
                    FillInBlankView(exercise: exercise, viewModel: viewModel)
                case .chooseTranslation:
                    ChooseTranslationView(exercise: exercise, viewModel: viewModel)
                case .composeSentence:
                    ComposeSentenceView(exercise: exercise, viewModel: viewModel)
                case .morphologyDrill:
                    MorphologyDrillView(exercise: exercise, viewModel: viewModel)
                }

                Spacer()
            }
        }
    }

    private var sessionResults: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "star.fill")
                .font(.system(size: 48))
                .foregroundStyle(.yellow)
            Text("Exercises Complete!")
                .font(.title2)
                .fontWeight(.semibold)
            Text("\(viewModel.correctCount) / \(viewModel.exercises.count) correct")
                .font(.title3)
                .foregroundStyle(.secondary)
            Button("Try Again") {
                wordsInput = ""
                viewModel.exercises = []
                viewModel.sessionComplete = false
            }
            .buttonStyle(.borderedProminent)
            Spacer()
        }
    }

    private func generateExercises(cards: [VocabularyCard]) {
        let settings = settingsVM.getSettings(modelContext: modelContext)
        Task {
            await viewModel.generateExercises(
                cards: cards,
                sourceLanguage: settingsVM.sourceLanguageCode,
                targetLanguage: settingsVM.targetLanguageCode,
                settings: settings,
                modelContext: modelContext
            )
        }
    }
}
