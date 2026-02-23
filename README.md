# MyTranslate

Native macOS translator app with AI-powered linguistic analysis, spaced repetition vocabulary learning, and interactive translation discussions.

## Features

- **AI Translation** — supports multiple AI providers (OpenAI, Gemini, Anthropic, Ollama, DIAL) with structured JSON responses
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
- An API key for your AI provider of choice (or a running Ollama instance)

## Build & Install

```bash
# One-command release install to /Applications
./scripts/install_release.sh

# Optional: custom install location
./scripts/install_release.sh --install-dir /tmp/MyApps --no-open
```

Or build manually in Xcode / CLI and copy `build/Build/Products/Release/MyTranslate.app`.

## Local Validation

```bash
# Build app (Debug)
make build

# Offline regression tests (XCTest, no API keys required)
make test-regression

# Provider smoke checks (missing keys => SKIP)
make smoke

# Full release gate: build + offline tests + smoke
make release-check
```

## Setup

1. Launch the app
2. Go to **Settings** in the sidebar
3. Choose your AI provider from the dropdown

## Security & Privacy Notes

- Your API key is stored in macOS Keychain; app settings and history are stored locally via SwiftData.
- Translation text is sent to the selected AI provider’s API endpoint.
- For long-lived credentials, prefer provider keys with scope limits and regular rotation.

## AI Provider Configuration

The app supports five providers. Select one in Settings — the endpoint and default model are filled in automatically.

| Provider | Default Model | Notes |
|----------|--------------|-------|
| **OpenAI** | `gpt-4o` | Requires API key from [platform.openai.com](https://platform.openai.com) |
| **Gemini** | `gemini-2.5-flash` | Requires API key from [aistudio.google.com](https://aistudio.google.com) |
| **Anthropic** | `claude-opus-4-6` | Requires API key from [console.anthropic.com](https://console.anthropic.com) |
| **Ollama** | `llama3.2` | No key needed — run [Ollama](https://ollama.com) locally (`ollama pull llama3.2`) |
| **DIAL** | _(custom)_ | OpenAI-compatible proxy — requires a custom endpoint (some deployments may require VPN); example: [AI DIAL](https://github.com/epam/ai-dial) |

You can override the model name in Settings to use any model your provider supports (e.g. `gpt-4o-mini`, `gemini-2.0-flash`, `claude-sonnet-4-6`).

## Tech Stack

| Layer | Technology |
|-------|-----------|
| UI | SwiftUI (macOS 15+) |
| Persistence | SwiftData |
| Architecture | MVVM with @Observable |
| AI Backend | OpenAI, Gemini, Anthropic, Ollama, DIAL via custom URLSession client |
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
│   ├── AIClientProtocol.swift    # Protocol for AI clients
│   ├── OpenAICompatibleClient.swift  # HTTP client for DIAL/OpenAI/Gemini/Ollama
│   ├── AnthropicClient.swift     # Native Anthropic Messages API client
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

## Contributing

See `CONTRIBUTING.md` for development workflow and PR expectations.

## Versioning

See `VERSIONING.md` for SemVer rules and auto-bump behavior after merges to `main`.
