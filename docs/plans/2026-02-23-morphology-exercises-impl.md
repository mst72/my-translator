# Morphology Exercises Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Redesign exercises to support Lithuanian morphological drilling (declensions, conjugations) with a language-aware diacritic character picker, so the user can study the target language rather than the source language.

**Architecture:** Add `partOfSpeech` to `VocabularyCard`; pass rich card context (target word + POS + context sentence) to AI; introduce a `morphology_drill` exercise type; add `DiacriticCharacterPicker` reused in all text-input exercises; use diacritic-insensitive answer comparison.

**Tech Stack:** Swift 6, SwiftUI, SwiftData, AIService (multi-provider), `String.folding(options:)` for diacritic stripping.

---

## Task 1: Add `partOfSpeech` to VocabularyCard

**Files:**
- Modify: `MyTranslate/Models/VocabularyCard.swift`
- Modify: `MyTranslate/ViewModels/TranslatorViewModel.swift:142-166`
- Modify: `MyTranslate/Views/Translator/InterlinearView.swift:41-46`

### Step 1: Add field to VocabularyCard

In `VocabularyCard.swift`, after line 10 (`var targetLanguage: String`), add the field and update `init`:

```swift
// after var targetLanguage: String
var partOfSpeech: String?
```

Update `init` signature (currently line 26-32):

```swift
init(
    word: String,
    translation: String,
    context: String = "",
    sourceLanguage: String = "",
    targetLanguage: String = "",
    partOfSpeech: String? = nil
) {
    self.word = word
    self.translation = translation
    self.context = context
    self.sourceLanguage = sourceLanguage
    self.targetLanguage = targetLanguage
    self.partOfSpeech = partOfSpeech
    self.createdAt = Date()
    self.due = Date()
    self.stability = 0
    self.difficulty = 0
    self.reps = 0
    self.lapses = 0
    self.fsrsState = 0
    self.reviewRecords = []
}
```

### Step 2: Update `addToVocabulary` in TranslatorViewModel

In `TranslatorViewModel.swift`, update the method signature and card creation (lines 142-166):

```swift
func addToVocabulary(
    word: String,
    translation: String,
    context: String,
    partOfSpeech: String? = nil,
    modelContext: ModelContext
) {
    let card = VocabularyCard(
        word: word,
        translation: translation,
        context: context,
        sourceLanguage: sourceLanguageCode,
        targetLanguage: targetLanguageCode,
        partOfSpeech: partOfSpeech
    )
    card.translationRecord = currentRecord
    modelContext.insert(card)
    try? modelContext.save()

    addedToVocabularyWord = word
    Task {
        try? await Task.sleep(for: .seconds(2))
        if addedToVocabularyWord == word {
            addedToVocabularyWord = nil
        }
    }
}
```

### Step 3: Pass partOfSpeech from InterlinearView

In `InterlinearView.swift` lines 41-46, update the call:

```swift
return Button {
    viewModel.addToVocabulary(
        word: word.source,
        translation: word.translation,
        context: record.sourceText,
        partOfSpeech: word.partOfSpeech,
        modelContext: modelContext
    )
}
```

### Step 4: Build and verify

```bash
make build
```
Expected: `** BUILD SUCCEEDED **`

### Step 5: Commit

```bash
git add MyTranslate/Models/VocabularyCard.swift \
        MyTranslate/ViewModels/TranslatorViewModel.swift \
        MyTranslate/Views/Translator/InterlinearView.swift
git commit -m "feat: add partOfSpeech to VocabularyCard and thread through addToVocabulary"
```

---

## Task 2: Add `morphology_drill` exercise type

**Files:**
- Modify: `MyTranslate/Models/Exercise.swift:4-8`

### Step 1: Add enum case

In `Exercise.swift` replace the enum (lines 4-8):

```swift
enum ExerciseType: String, Codable, CaseIterable {
    case fillInBlank = "fill_in_blank"
    case chooseTranslation = "choose_translation"
    case composeSentence = "compose_sentence"
    case morphologyDrill = "morphology_drill"
}
```

### Step 2: Build

```bash
make build
```
Expected: `** BUILD SUCCEEDED **`

### Step 3: Commit

```bash
git add MyTranslate/Models/Exercise.swift
git commit -m "feat: add morphology_drill exercise type"
```

---

## Task 3: Create DiacriticService

**Files:**
- Create: `MyTranslate/Utilities/DiacriticService.swift`

### Step 1: Create the file

```swift
import Foundation

enum DiacriticService {
    /// Special characters per BCP-47 language code.
    /// Returns empty array if language uses only ASCII.
    static func characters(for languageCode: String) -> [String] {
        switch languageCode {
        case "lt": return ["ą","č","ę","ė","į","š","ų","ū","ž",
                           "Ą","Č","Ę","Ė","Į","Š","Ų","Ū","Ž"]
        case "pl": return ["ą","ć","ę","ł","ń","ó","ś","ź","ż",
                           "Ą","Ć","Ę","Ł","Ń","Ó","Ś","Ź","Ż"]
        case "de": return ["ä","ö","ü","ß","Ä","Ö","Ü"]
        case "fr": return ["à","â","ä","é","è","ê","ë","î","ï",
                           "ô","ù","û","ü","ç","œ","æ"]
        case "es": return ["á","é","í","ó","ú","ñ","ü","¿","¡"]
        default:   return []
        }
    }

    /// Returns true if the answer is acceptable, ignoring diacritical marks.
    static func matches(_ input: String, expected: String) -> Bool {
        let normalize: (String) -> String = {
            $0.folding(options: .diacriticInsensitive, locale: .current)
              .lowercased()
              .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return normalize(input) == normalize(expected)
    }

    /// Returns true only for an exact (case-insensitive, whitespace-trimmed) match.
    static func exactMatches(_ input: String, expected: String) -> Bool {
        input.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            == expected.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
```

### Step 2: Build

```bash
make build
```
Expected: `** BUILD SUCCEEDED **`

### Step 3: Commit

```bash
git add MyTranslate/Utilities/DiacriticService.swift
git commit -m "feat: add DiacriticService with per-language special characters and fuzzy matching"
```

---

## Task 4: Create DiacriticCharacterPicker view

**Files:**
- Create: `MyTranslate/Views/Exercises/DiacriticCharacterPicker.swift`

### Step 1: Create the view

```swift
import SwiftUI

/// A horizontal strip of clickable special characters for a given language.
/// Hidden automatically if the language has no special characters.
struct DiacriticCharacterPicker: View {
    let languageCode: String
    let onSelect: (String) -> Void

    private var characters: [String] {
        DiacriticService.characters(for: languageCode)
    }

    var body: some View {
        if !characters.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(characters, id: \.self) { char in
                        Button(char) { onSelect(char) }
                            .buttonStyle(.bordered)
                            .font(.system(.body, design: .monospaced))
                            .frame(minWidth: 28)
                    }
                }
                .padding(.horizontal, 4)
            }
            .frame(height: 36)
        }
    }
}
```

### Step 2: Build

```bash
make build
```
Expected: `** BUILD SUCCEEDED **`

### Step 3: Commit

```bash
git add MyTranslate/Views/Exercises/DiacriticCharacterPicker.swift
git commit -m "feat: add DiacriticCharacterPicker view"
```

---

## Task 5: Update answer checking to use DiacriticService

**Files:**
- Modify: `MyTranslate/ViewModels/ExerciseViewModel.swift:72-79`

### Step 1: Update submitAnswer

Replace lines 72-79 in `ExerciseViewModel.swift`:

```swift
func submitAnswer(_ answer: String, modelContext: ModelContext) {
    guard let exercise = currentExercise else { return }
    exercise.userAnswer = answer
    exercise.isCorrect = DiacriticService.matches(answer, expected: exercise.correctAnswer)
    exercise.completedAt = Date()
    try? modelContext.save()
}
```

Note: `DiacriticService.matches` accepts answers that differ only in diacritics. For `choose_translation` this is irrelevant (selection, not typed), but it's harmless.

### Step 2: Build

```bash
make build
```
Expected: `** BUILD SUCCEEDED **`

### Step 3: Commit

```bash
git add MyTranslate/ViewModels/ExerciseViewModel.swift
git commit -m "feat: use diacritic-insensitive answer matching in exercises"
```

---

## Task 6: Update FillInBlankView with DiacriticCharacterPicker

**Files:**
- Modify: `MyTranslate/Views/Exercises/FillInBlankView.swift`

### Step 1: Add picker and append-character helper

Replace the full `FillInBlankView.swift`:

```swift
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
```

### Step 2: Build

```bash
make build
```
Expected: `** BUILD SUCCEEDED **`

### Step 3: Commit

```bash
git add MyTranslate/Views/Exercises/FillInBlankView.swift
git commit -m "feat: add DiacriticCharacterPicker to FillInBlankView"
```

---

## Task 7: Create MorphologyDrillView

**Files:**
- Create: `MyTranslate/Views/Exercises/MorphologyDrillView.swift`

### Step 1: Create the view

Morphology drill is like fill-in-blank but shows the context sentence below for reference.

```swift
import SwiftUI
import SwiftData

struct MorphologyDrillView: View {
    let exercise: Exercise
    @Bindable var viewModel: ExerciseViewModel
    @Environment(\.modelContext) private var modelContext
    @State private var answer = ""
    @State private var submitted = false

    var body: some View {
        VStack(spacing: 20) {
            Text("Morphology")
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

            // Context sentence for reference
            if !exercise.relatedWord.isEmpty {
                Divider()
                    .frame(maxWidth: 400)
                VStack(spacing: 2) {
                    Text("Context")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    Text(exercise.relatedWord)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 500)
                }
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
```

> **Note on `relatedWord` field reuse:** We repurpose the existing `relatedWord: String` field on `Exercise` to store the context sentence for `morphology_drill` exercises. This avoids a model migration. The AI prompt will be instructed to put the context sentence in `relatedWord`.

### Step 2: Build

```bash
make build
```
Expected: `** BUILD SUCCEEDED **`

### Step 3: Commit

```bash
git add MyTranslate/Views/Exercises/MorphologyDrillView.swift
git commit -m "feat: add MorphologyDrillView with context sentence and diacritic picker"
```

---

## Task 8: Route `morphology_drill` in ExerciseSessionView

**Files:**
- Modify: `MyTranslate/Views/Exercises/ExerciseSessionView.swift` (the `switch` on exercise type in `sessionContent`)

### Step 1: Find the switch block

Locate the view routing in `sessionContent` (around lines 97-104). It looks like:

```swift
switch exercise.exerciseType {
case .fillInBlank:
    FillInBlankView(exercise: exercise, viewModel: viewModel)
case .chooseTranslation:
    ChooseTranslationView(exercise: exercise, viewModel: viewModel)
case .composeSentence:
    ComposeSentenceView(exercise: exercise, viewModel: viewModel)
}
```

### Step 2: Add morphologyDrill case

```swift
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
```

### Step 3: Build

```bash
make build
```
Expected: `** BUILD SUCCEEDED **`

### Step 4: Commit

```bash
git add MyTranslate/Views/Exercises/ExerciseSessionView.swift
git commit -m "feat: route morphology_drill exercises to MorphologyDrillView"
```

---

## Task 9: Update AI prompt for morphology exercises

**Files:**
- Modify: `MyTranslate/Services/AIPrompts.swift:61-82`

### Step 1: Replace `exerciseGeneration` method

```swift
struct VocabularyCardContext {
    let targetWord: String       // Lithuanian (or any target language)
    let nativeWord: String       // Russian (or any source language)
    let partOfSpeech: String?
    let contextSentence: String  // Full target-language sentence
}
```

Add this struct to `AIPrompts.swift` (before or after the enum, at file scope).

Then replace the `exerciseGeneration` static method:

```swift
static func exerciseGeneration(
    cards: [VocabularyCardContext],
    sourceLanguage: String,
    targetLanguage: String
) -> String {
    let cardDescriptions = cards.map { card -> String in
        var desc = "- \(card.targetWord) (\(targetLanguage)"
        if let pos = card.partOfSpeech { desc += ", \(pos)" }
        desc += ") = \(card.nativeWord) (\(sourceLanguage))"
        if !card.contextSentence.isEmpty {
            desc += "\n  Context: \"\(card.contextSentence)\""
        }
        return desc
    }.joined(separator: "\n")

    return """
    You are a \(targetLanguage) language teacher creating morphological exercises.

    Words to practice:
    \(cardDescriptions)

    Create a JSON object with an "exercises" array. For each word create exactly 3 exercises:

    1. "morphology_drill" type: Ask the student to produce a specific morphological form.
       Use forms relevant to \(targetLanguage) grammar (cases, conjugations, declensions).
       Example prompts: "What is the genitive singular of 'knyga'?", "Conjugate 'eiti' in 2nd person singular present."
       Required fields: "type", "prompt" (the task), "correct_answer" (exact expected form),
       "relatedWord" (the context sentence, for reference), "options" (empty array), "words" (empty array)

    2. "fill_in_blank" type: Use the real context sentence with one word replaced by ___.
       Required fields: "type", "prompt" (sentence with ___), "correct_answer" (exact word that fills the blank),
       "relatedWord" (the original full sentence), "options" (empty array), "words" (empty array)

    3. "choose_translation" type: Choose the correct \(sourceLanguage) meaning of the \(targetLanguage) word.
       Required fields: "type", "prompt" (the \(targetLanguage) word), "correct_answer" (correct \(sourceLanguage) meaning),
       "options" (array of 4 choices in \(sourceLanguage) including the correct one), "relatedWord" (""), "words" (empty array)

    Focus on real \(targetLanguage) morphological patterns. Make exercises educational and accurate.
    Output pure JSON only.
    """
}
```

### Step 2: Update `AIResponseModels.swift` — add `relatedWord` to ExerciseItem

In `AIResponseModels.swift`, update `ExerciseItem` (lines 70-76):

```swift
struct ExerciseItem: Codable {
    let type: String
    let prompt: String
    let correct_answer: String
    let relatedWord: String?
    let options: [String]?
    let words: [String]?
}
```

### Step 3: Build

```bash
make build
```
Expected: `** BUILD SUCCEEDED **`

### Step 4: Commit

```bash
git add MyTranslate/Services/AIPrompts.swift \
        MyTranslate/Services/AIResponseModels.swift
git commit -m "feat: morphology-focused AI exercise prompt with context sentences"
```

---

## Task 10: Update AIService and ExerciseViewModel to use card contexts

**Files:**
- Modify: `MyTranslate/Services/AIService.swift:152-197`
- Modify: `MyTranslate/ViewModels/ExerciseViewModel.swift:25-70`
- Modify: `MyTranslate/Views/Exercises/ExerciseSessionView.swift` (line 42)

### Step 1: Update AIService.generateExercises signature

In `AIService.swift`, replace the method signature and prompt call (lines 152-175):

```swift
func generateExercises(
    cards: [VocabularyCardContext],
    sourceLanguage: String,
    targetLanguage: String,
    endpoint: String,
    apiKey: String,
    model: String,
    provider: AIProvider
) async throws -> ExerciseSetResponse {
    isGeneratingExercises = true
    error = nil
    defer { isGeneratingExercises = false }

    let systemPrompt = AIPrompts.exerciseGeneration(
        cards: cards,
        sourceLanguage: sourceLanguage,
        targetLanguage: targetLanguage
    )

    let wordList = cards.map(\.targetWord).joined(separator: ", ")
    let messages = [
        ChatMessage(role: "system", content: systemPrompt),
        ChatMessage(role: "user", content: "Generate exercises for: \(wordList)")
    ]

    debug.log("Generating exercises for: \(wordList), provider: \(provider.displayName)", level: .request)
    // ... rest of the method unchanged (responseText fetch, decode) ...
```

Keep the rest of the method body unchanged (lines 177-197).

### Step 2: Update ExerciseViewModel.generateExercises

Replace the method signature and card-building logic (lines 25-70):

```swift
func generateExercises(
    cards: [VocabularyCard],
    sourceLanguage: String,
    targetLanguage: String,
    settings: UserSettings,
    modelContext: ModelContext
) async {
    isGenerating = true
    error = nil
    let apiKey = KeychainService.shared.readOrLegacy(settings.apiKey)

    let contexts = cards.map { card in
        VocabularyCardContext(
            targetWord: card.translation,
            nativeWord: card.word,
            partOfSpeech: card.partOfSpeech,
            contextSentence: card.translationRecord?.translatedText ?? ""
        )
    }

    do {
        let response = try await aiService.generateExercises(
            cards: contexts,
            sourceLanguage: LanguageService.shared.languageName(for: sourceLanguage),
            targetLanguage: LanguageService.shared.languageName(for: targetLanguage),
            endpoint: settings.endpoint,
            apiKey: apiKey,
            model: settings.model,
            provider: settings.aiProvider
        )

        exercises = response.exercises.map { item in
            let ex = Exercise(
                type: ExerciseType(rawValue: item.type) ?? .fillInBlank,
                relatedWord: item.relatedWord ?? "",
                sourceLanguage: sourceLanguage,
                targetLanguage: targetLanguage,
                prompt: item.prompt,
                correctAnswer: item.correct_answer,
                options: item.options,
                words: item.words
            )
            modelContext.insert(ex)
            return ex
        }
        try? modelContext.save()

        currentIndex = 0
        isInSession = !exercises.isEmpty
        sessionComplete = false
    } catch {
        self.error = error.localizedDescription
    }

    isGenerating = false
}
```

### Step 3: Update ExerciseSessionView call site

In `ExerciseSessionView.swift`, find the "Generate from Vocabulary" button action (around line 41-44):

```swift
// Old:
let words = vocabularyVM.dueCards.prefix(5).map(\.word)
if !words.isEmpty {
    generateExercises(words: Array(words))
}

// New:
let cards = Array(vocabularyVM.dueCards.prefix(5))
if !cards.isEmpty {
    generateExercises(cards: cards)
}
```

Also update the `generateExercises` helper at the bottom of `ExerciseSessionView.swift` (the private func that calls `viewModel.generateExercises`). It takes `words: [String]` — change to `cards: [VocabularyCard]`:

```swift
private func generateExercises(cards: [VocabularyCard]) {
    Task {
        await viewModel.generateExercises(
            cards: cards,
            sourceLanguage: settingsVM.sourceLanguageCode,
            targetLanguage: settingsVM.targetLanguageCode,
            settings: settingsVM.settings,
            modelContext: modelContext
        )
    }
}
```

Also handle the manual word input path (TextField): when the user types words manually, build minimal `VocabularyCardContext` objects:

```swift
// Manual words path (TextField input):
let manualContexts = words.map {
    VocabularyCardContext(targetWord: $0, nativeWord: "", partOfSpeech: nil, contextSentence: "")
}
```

Find where `generateExercises(words:)` is called for the manual path and update accordingly.

### Step 4: Build

```bash
make build
```
Expected: `** BUILD SUCCEEDED **`

### Step 5: Commit

```bash
git add MyTranslate/Services/AIService.swift \
        MyTranslate/ViewModels/ExerciseViewModel.swift \
        MyTranslate/Views/Exercises/ExerciseSessionView.swift
git commit -m "feat: pass rich card context (target word + POS + sentence) to exercise AI"
```

---

## Task 11: End-to-end manual test

1. Run `make run`
2. In Translator: translate a Russian sentence → Lithuanian
3. Click "Interlinear" tab — verify Lithuanian words shown
4. Click a word — verify "added to vocabulary" toast appears
5. Go to Vocabulary — verify card shows Lithuanian word as `translation`, part of speech present
6. Go to Exercises → "Generate from Vocabulary"
7. Verify exercises generated include `morphology_drill` type
8. In a text-input exercise — verify diacritic picker appears for Lithuanian (`ą č ę ė ...`)
9. Click a diacritic character — verify it appends to answer field
10. Submit answer without diacritics (e.g. `pasakyk` → `pasakyk`) — verify accepted
11. Complete session — verify score shown

If generation fails, check debug log (ladybug icon) for AI response parsing errors.

---

## Summary of new files

| File | Purpose |
|---|---|
| `MyTranslate/Utilities/DiacriticService.swift` | Language → special chars mapping, fuzzy match |
| `MyTranslate/Views/Exercises/DiacriticCharacterPicker.swift` | Reusable picker strip |
| `MyTranslate/Views/Exercises/MorphologyDrillView.swift` | Morphology drill UI |

## Summary of modified files

| File | Change |
|---|---|
| `Models/VocabularyCard.swift` | + `partOfSpeech: String?` |
| `Models/Exercise.swift` | + `morphology_drill` case |
| `Services/AIResponseModels.swift` | + `relatedWord` in ExerciseItem |
| `Services/AIPrompts.swift` | + `VocabularyCardContext`, morphology prompt |
| `Services/AIService.swift` | `generateExercises` takes `[VocabularyCardContext]` |
| `ViewModels/TranslatorViewModel.swift` | `addToVocabulary` takes `partOfSpeech` |
| `ViewModels/ExerciseViewModel.swift` | takes `[VocabularyCard]`, uses DiacriticService |
| `Views/Translator/InterlinearView.swift` | passes `word.partOfSpeech` |
| `Views/Exercises/FillInBlankView.swift` | + DiacriticCharacterPicker |
| `Views/Exercises/ExerciseSessionView.swift` | passes cards, routes morphologyDrill |
