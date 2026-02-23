# Morphology Exercises Design

**Date:** 2026-02-23
**Goal:** Redesign exercises to support morphological drilling (declensions, conjugations) for the target language, with a language-aware diacritic character picker.

---

## Problem

The current exercise system passes the source-language word (Russian) to the AI and generates generic vocabulary exercises. There is no support for morphological practice, and users without a target-language keyboard cannot type diacritical characters (e.g. Lithuanian: ą č ę ė į š ų ū ž).

---

## Design

### 1. VocabularyCard — add `partOfSpeech`

Add `partOfSpeech: String?` to the `VocabularyCard` SwiftData model. The value comes from `InterlinearWord.partOfSpeech` (English strings: `"Verb"`, `"Pronoun"`, etc.) and is stored when the user clicks a word in the Interlinear tab.

**Changed files:**
- `Models/VocabularyCard.swift` — add field
- `ViewModels/TranslatorViewModel.swift` — `addToVocabulary()` accepts `partOfSpeech`
- `Views/Translator/InterlinearView.swift` — pass `word.partOfSpeech`

### 2. Exercise generation — richer card context

Instead of passing `[card.word]` (Russian words), pass a structured context per card:

```swift
struct VocabularyCardContext {
    let word: String          // target language (Lithuanian)
    let nativeEquivalent: String  // source language (Russian)
    let partOfSpeech: String?
    let contextSentence: String   // full target-language sentence from translation
}
```

The `contextSentence` comes from `card.translationRecord?.translatedText` (the Lithuanian translation).

**Changed files:**
- `ViewModels/ExerciseViewModel.swift` — build `[VocabularyCardContext]` from due cards
- `Services/AIService.swift` — updated `generateExercises()` signature
- `Services/AIPrompts.swift` — new morphology-focused prompt

### 3. AI prompt — morphology focus

New prompt instructs the AI to generate **3 exercises per card**:

1. **`morphology_drill`** — ask for a specific morphological form:
   *"What is the genitive singular of 'knyga'?"*
   *"Conjugate 'eiti' in 2nd person singular present."*

2. **`fill_in_blank`** — use the real context sentence:
   *"Fill in the blank: Šiai, ___ man ką nors."*
   Expected answer is the correct form.

3. **`choose_translation`** — basic recall (target → source).

`compose_sentence` is removed from the generated set (not useful for morphology).

### 4. New exercise type: `morphology_drill`

Add `morphology_drill` to the `ExerciseType` enum. UI is identical to `FillInBlankView` but shows the context sentence below the prompt:

```
Prompt: Put "pasakyti" in 2nd person singular present

[ text field                        ]
[ą][č][ę][ė][į][š][ų][ū][ž]

Context: Šiai, pasakyk man ką nors
```

**Changed files:**
- `Models/Exercise.swift` — add `morphology_drill` case
- `Views/Exercises/MorphologyDrillView.swift` — new view (reuses FillInBlankView logic + context)
- `Views/Exercises/ExerciseSessionView.swift` — route to `MorphologyDrillView`

### 5. Answer checking — diacritic-insensitive fuzzy match

For text-input exercises (`fill_in_blank`, `morphology_drill`), answers are accepted if they match after stripping diacritics. Exact match is still preferred (shown with full green feedback); diacritic-stripped match is accepted but shown with a softer "close enough" state (e.g. yellow/orange).

```swift
// Utilities/StringNormalization.swift
func stripDiacritics(_ s: String) -> String {
    s.folding(options: .diacriticInsensitive, locale: .current).lowercased()
}
```

`ExerciseViewModel.submitAnswer()` uses this for comparison.

### 6. DiacriticCharacterPicker — language-aware component

A reusable SwiftUI component shown above the text field in any text-input exercise.

```swift
struct DiacriticCharacterPicker: View {
    let languageCode: String
    let onSelect: (String) -> Void
}
```

The mapping `languageCode → [String]` lives in a new `DiacriticService` (or static dict in the component):

| Language | Characters |
|---|---|
| `lt` (Lithuanian) | ą č ę ė į š ų ū ž |
| `pl` (Polish) | ą ć ę ł ń ó ś ź ż |
| `de` (German) | ä ö ü ß |
| `fr` (French) | à â ä é è ê ë î ï ô ù û ü ç |
| `es` (Spanish) | á é í ó ú ñ ü |
| others | (hidden — no picker shown) |

The picker is hidden if the language has no special characters.

**New files:**
- `Views/Exercises/DiacriticCharacterPicker.swift`
- `Utilities/DiacriticService.swift`

---

## Data Flow

```
InterlinearView (click word)
  → addToVocabulary(word, translation, partOfSpeech, context)
  → VocabularyCard { word=RU, translation=LT, partOfSpeech, context=RU sentence }

ExerciseViewModel.generateExercises()
  → build VocabularyCardContext from due cards
      (word=LT, nativeEquivalent=RU, partOfSpeech, contextSentence=LT sentence)
  → AIService.generateExercises(contexts)
  → AI returns: morphology_drill + fill_in_blank + choose_translation
  → Exercise[] stored in SwiftData

ExerciseSessionView
  → routes by exerciseType
  → MorphologyDrillView / FillInBlankView / ChooseTranslationView
  → DiacriticCharacterPicker(languageCode: targetLanguage)
  → submitAnswer() → diacritic-insensitive comparison
```

---

## Out of Scope

- AI-verified answer checking (call AI to evaluate free-form morphological answers)
- Sentence-based exercises from translation history (Approach C)
- SRS integration for morphology drills (exercises don't update card FSRS state yet)
