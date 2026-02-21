# MyTranslate

Native macOS translator app with AI-powered linguistic analysis, spaced repetition vocabulary learning, and interactive translation discussions.

## Features

- **AI Translation** — powered by [EPAM AI DIAL](https://github.com/epam/ai-dial) (OpenAI-compatible) with structured JSON responses
- **Interlinear View** — word-by-word breakdown with part-of-speech tags; click any word to save it to vocabulary
- **Morphological Analysis** — lemma, features, and translation for each word
- **Grammar Rules** — contextual grammar explanations extracted from translations
- **Discussion Mode** — chat with AI about any translation (SSE streaming)
- **SRS Vocabulary** — spaced repetition flashcards using FSRS v5 algorithm
- **AI Exercises** — fill-in-the-blank, multiple choice, sentence composition
- **Text-to-Speech** — listen to source and translated text (40+ languages)
- **Language Detection** — automatic suggestion based on input text
- **Menu Bar** — quick-translate without switching windows
- **Translation History** — searchable archive of all translations

## Requirements

- macOS 15.0+
- Xcode 16+
- DIAL API access (corporate VPN required)

## Build & Install

```bash
# Build release
xcodebuild -project MyTranslate.xcodeproj -scheme MyTranslate -configuration Release -derivedDataPath build

# Install to Applications (launch via Spotlight)
cp -R build/Build/Products/Release/MyTranslate.app /Applications/
```

Or open `MyTranslate.xcodeproj` in Xcode and run with Cmd+R.

## Setup

1. Launch the app
2. Go to **Settings** in the sidebar
3. Enter your DIAL API endpoint and API key
4. Select a model (default: `claude-sonnet-4-5@20250929`)
5. Start translating

## Tech Stack

| Layer | Technology |
|-------|-----------|
| UI | SwiftUI (macOS 15+) |
| Persistence | SwiftData |
| Architecture | MVVM with @Observable |
| AI Backend | [EPAM AI DIAL](https://github.com/epam/ai-dial) via custom URLSession client |
| SRS | [swift-fsrs](https://github.com/4rays/swift-fsrs) (FSRS v5) |
| TTS | AVSpeechSynthesizer |
| NLP | Apple NaturalLanguage framework |
| Concurrency | Swift 6 strict concurrency |

## Project Structure

```
MyTranslate/
├── MyTranslateApp.swift          # Entry point, SwiftData container, MenuBarExtra
├── Models/                       # SwiftData @Model classes
│   ├── TranslationRecord.swift   # Central entity with relationships
│   ├── VocabularyCard.swift      # SRS card with FSRS state
│   └── ...                       # MorphologyEntry, GrammarRule, Exercise, etc.
├── Services/
│   ├── DIALClient.swift          # HTTP client (non-streaming + SSE)
│   ├── AIService.swift           # Translation, discussion, exercise generation
│   ├── SRSService.swift          # FSRS bridge
│   └── ...                       # TTS, Language detection, Prompts
├── ViewModels/                   # @Observable view models
├── Views/
│   ├── Translator/               # Translation UI + linguistic panels
│   ├── Discussion/               # AI chat interface
│   ├── Vocabulary/               # Flashcard sessions
│   ├── Exercises/                # AI-generated exercises
│   └── ...                       # History, Settings, MenuBar
└── Utilities/                    # FlowLayout, Constants
```

## Keyboard Shortcuts

| Shortcut | Action |
|----------|--------|
| Cmd+Return | Translate |
| Space | Flip flashcard |
| 1-4 | Rate flashcard (Again/Hard/Good/Easy) |
