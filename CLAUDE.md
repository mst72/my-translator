# MyTranslate — macOS Native Translator App

## Overview
Native macOS translator with AI-powered features, SRS vocabulary learning, morphological analysis, and translation discussions. Built with SwiftUI + SwiftData targeting macOS 15+.

## Architecture
- **Pattern**: MVVM with @Observable ViewModels
- **Persistence**: SwiftData (ModelContainer in App entry point)
- **AI Backend**: Multi-provider AI client (DIAL, OpenAI, Gemini, Ollama, Anthropic) via custom URLSession client
- **SRS**: swift-fsrs (FSRS v5 algorithm) for spaced repetition
- **TTS**: AVSpeechSynthesizer
- **NLP**: Apple NaturalLanguage framework

## AI Provider Configuration (default: DIAL for EPAM users)

The app supports multiple AI providers: **DIAL** (Azure OpenAI-compatible proxy), **OpenAI**, **Gemini**, **Ollama**, and **Anthropic**. Each provider has its own sensible default model via `AIProvider.defaultModel`. Provider and key are configured in Settings.

DIAL reference (for EPAM users on VPN):
- **Endpoint**: `https://ai-proxy.lab.epam.com`
- **URL Pattern**: `{endpoint}/openai/deployments/{model}/chat/completions?api-version={version}`
- **API Version**: `2024-02-01`
- **Model**: `claude-sonnet-4-5@20250929`
- **Auth Header**: `api-key: {key}`
- **VPN Required**: DIAL is only accessible via corporate VPN

## Key Conventions
- Swift 6 strict concurrency
- All AI responses use JSON mode with structured Codable models
- SSE streaming only for discussion/chat (not translation)
- VocabularyCard stores FSRS state as primitives (not FSRS structs) for SwiftData compatibility
- Graceful offline handling: history, SRS, TTS work without AI
- Provider/model constants live under `Constants.AI` (formerly `Constants.DIAL`)

## Project Structure
```
MyTranslate/
├── MyTranslateApp.swift          # @main, SwiftData container
├── Models/                       # SwiftData @Model classes
├── Services/                     # AI, TTS, SRS, Language services
├── ViewModels/                   # @Observable view models
├── Views/                        # SwiftUI views by feature
└── Utilities/                    # FlowLayout, Constants
```

## Development Rules

- **Never commit directly to `main`** — always use a feature branch (`git checkout -b feature/...`)
- **Workflow**: feature branch → commit → PR (or merge locally) → delete branch
- A pre-commit hook in `.githooks/pre-commit` enforces this. Activate once per clone:
  ```bash
  git config core.hooksPath .githooks
  ```

## Version
Current: `0.1.0` (set via `MARKETING_VERSION` in project.pbxproj — shown in window title and About panel).

## Build & Run
```bash
xcodebuild -project MyTranslate.xcodeproj -scheme MyTranslate -configuration Debug build
# Or open MyTranslate.xcodeproj in Xcode
```
