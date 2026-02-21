import SwiftUI
import SwiftData

struct ComposeSentenceView: View {
    let exercise: Exercise
    @Bindable var viewModel: ExerciseViewModel
    @Environment(\.modelContext) private var modelContext
    @State private var selectedWords: [String] = []
    @State private var availableWords: [String] = []
    @State private var submitted = false

    var body: some View {
        VStack(spacing: 20) {
            Text("Compose the Sentence")
                .font(.headline)
                .foregroundStyle(.secondary)

            Text(exercise.prompt)
                .font(.title3)
                .multilineTextAlignment(.center)
                .padding()
                .frame(maxWidth: 500)

            // Composed sentence area
            FlowLayout(spacing: 6) {
                ForEach(Array(selectedWords.enumerated()), id: \.offset) { index, word in
                    Button {
                        if !submitted {
                            availableWords.append(word)
                            selectedWords.remove(at: index)
                        }
                    } label: {
                        Text(word)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.accentColor.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(minHeight: 50)
            .frame(maxWidth: 500)
            .padding()
            .background(.background.secondary)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            // Available words
            FlowLayout(spacing: 6) {
                ForEach(Array(availableWords.enumerated()), id: \.offset) { index, word in
                    Button {
                        if !submitted {
                            selectedWords.append(word)
                            availableWords.remove(at: index)
                        }
                    } label: {
                        Text(word)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.secondary.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: 500)

            if submitted {
                if exercise.isCorrect == true {
                    Label("Correct!", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .font(.headline)
                } else {
                    VStack(spacing: 4) {
                        Label("Incorrect", systemImage: "xmark.circle.fill")
                            .foregroundStyle(.red)
                            .font(.headline)
                        Text("Correct: \(exercise.correctAnswer)")
                            .foregroundStyle(.secondary)
                    }
                }

                Button("Next") {
                    viewModel.nextExercise()
                }
                .buttonStyle(.bordered)
            } else {
                HStack {
                    Button("Clear") {
                        availableWords.append(contentsOf: selectedWords)
                        selectedWords.removeAll()
                    }
                    .buttonStyle(.bordered)
                    .disabled(selectedWords.isEmpty)

                    Button("Submit") { submit() }
                        .buttonStyle(.borderedProminent)
                        .disabled(selectedWords.isEmpty)
                }
            }
        }
        .padding()
        .onAppear {
            availableWords = exercise.words
        }
    }

    private func submit() {
        let answer = selectedWords.joined(separator: " ")
        submitted = true
        viewModel.submitAnswer(answer, modelContext: modelContext)
    }
}
