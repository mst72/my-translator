import SwiftUI
import SwiftData

struct FillInBlankView: View {
    let exercise: Exercise
    @Bindable var viewModel: ExerciseViewModel
    @Environment(\.modelContext) private var modelContext
    @State private var answer = ""
    @State private var submitted = false

    var body: some View {
        VStack(spacing: 20) {
            Text("Fill in the Blank")
                .font(.headline)
                .foregroundStyle(.secondary)

            Text(exercise.prompt)
                .font(.title3)
                .multilineTextAlignment(.center)
                .padding()
                .frame(maxWidth: 500)

            TextField("Your answer", text: $answer)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 300)
                .disabled(submitted)
                .onSubmit { submit() }

            DiacriticCharacterPicker(languageCode: exercise.targetLanguage) { char in
                answer.append(contentsOf: char)
            }
            .frame(maxWidth: 300)
            .opacity(submitted ? 0 : 1)

            if submitted {
                feedbackView
            } else {
                Button("Submit") { submit() }
                    .buttonStyle(.borderedProminent)
                    .disabled(answer.isEmpty)
            }

            if submitted {
                Button("Next") {
                    viewModel.nextExercise()
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
    }

    @ViewBuilder
    private var feedbackView: some View {
        if exercise.isCorrect == true {
            Label("Correct!", systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
                .font(.headline)
        } else {
            VStack(spacing: 4) {
                Label("Incorrect", systemImage: "xmark.circle.fill")
                    .foregroundStyle(.red)
                    .font(.headline)
                Text("Correct answer: \(exercise.correctAnswer)")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func submit() {
        submitted = true
        viewModel.submitAnswer(answer, modelContext: modelContext)
    }
}
