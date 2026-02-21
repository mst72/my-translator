import SwiftUI
import SwiftData

struct ChooseTranslationView: View {
    let exercise: Exercise
    @Bindable var viewModel: ExerciseViewModel
    @Environment(\.modelContext) private var modelContext
    @State private var selectedOption: String?
    @State private var submitted = false

    var body: some View {
        VStack(spacing: 20) {
            Text("Choose the Translation")
                .font(.headline)
                .foregroundStyle(.secondary)

            Text(exercise.prompt)
                .font(.title2)
                .fontWeight(.semibold)
                .padding()

            VStack(spacing: 8) {
                ForEach(exercise.options, id: \.self) { option in
                    Button {
                        if !submitted {
                            selectedOption = option
                        }
                    } label: {
                        HStack {
                            Text(option)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            if submitted {
                                if option == exercise.correctAnswer {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                } else if option == selectedOption {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(.red)
                                }
                            }
                        }
                        .padding()
                        .background(optionBackground(option))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: 400)
                }
            }

            if !submitted {
                Button("Submit") { submit() }
                    .buttonStyle(.borderedProminent)
                    .disabled(selectedOption == nil)
            } else {
                if exercise.isCorrect == true {
                    Label("Correct!", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .font(.headline)
                } else {
                    Label("Incorrect", systemImage: "xmark.circle.fill")
                        .foregroundStyle(.red)
                        .font(.headline)
                }

                Button("Next") {
                    viewModel.nextExercise()
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
    }

    private func optionBackground(_ option: String) -> some ShapeStyle {
        if !submitted {
            return option == selectedOption
                ? AnyShapeStyle(Color.accentColor.opacity(0.2))
                : AnyShapeStyle(Color.secondary.opacity(0.1))
        }
        if option == exercise.correctAnswer {
            return AnyShapeStyle(Color.green.opacity(0.2))
        }
        if option == selectedOption && option != exercise.correctAnswer {
            return AnyShapeStyle(Color.red.opacity(0.2))
        }
        return AnyShapeStyle(Color.secondary.opacity(0.1))
    }

    private func submit() {
        guard let option = selectedOption else { return }
        submitted = true
        viewModel.submitAnswer(option, modelContext: modelContext)
    }
}
