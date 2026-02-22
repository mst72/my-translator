# Multi-Provider AI Support + Security Fixes — Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Fix all security audit issues and add multi-provider AI support (DIAL, OpenAI, Gemini, Ollama, Anthropic native).

**Architecture:** Protocol + Adapters. `AIClientProtocol` defines the interface. `OpenAICompatibleClient` handles DIAL/OpenAI/Gemini/Ollama (same JSON format, different URL/auth). `AnthropicClient` handles native `/v1/messages` API. `AIService` creates the right client via factory. `UserSettings` stores provider as `String` for SwiftData compatibility.

**Tech Stack:** Swift 6 strict concurrency, SwiftData, `actor` types, `URLSession`, `AsyncThrowingStream`.

---

## Build Verification Command

After each task, run this to confirm no regressions:

```bash
cd /Users/a_marmuzevich/work/prj.mal.all/my-translator
xcodebuild -project MyTranslate.xcodeproj -scheme MyTranslate -configuration Debug build 2>&1 | grep -E "error:|warning:|BUILD (SUCCEEDED|FAILED)" | tail -20
```

Expected: `BUILD SUCCEEDED` (zero errors).

---

## Task 1: Security Fixes

**Files:**
- Modify: `MyTranslate/Utilities/Constants.swift`
- Modify: `MyTranslate/Services/DebugLogService.swift`
- Modify: `MyTranslate/Services/DIALClient.swift:26`

### Step 1: Fix Constants.swift

Replace the entire file with:

```swift
import Foundation

enum Constants {
    enum AI {
        static let defaultEndpoint = ""
        static let defaultModel = "gpt-4o"
        static let apiVersion = "2024-02-01"  // used by DIAL only
        static let translationTemperature: Double = 0.3
        static let discussionTemperature: Double = 0.7
        static let exerciseTemperature: Double = 0.8
        static let maxTranslationTokens = 4000
        static let maxDiscussionTokens = 2000
        static let maxExerciseTokens = 3000
    }

    enum SRS {
        static let maxNewCardsPerDay = 20
        static let maxReviewsPerDay = 100
    }

    enum App {
        static let appName = "MyTranslate"
    }
}
```

> Note: renamed `Constants.DIAL` → `Constants.AI`. References in `DIALClient.swift` (line 175: `Constants.DIAL.apiVersion`) and `SettingsViewModel.swift` (lines 7–8) need updating in later tasks.

### Step 2: Fix DebugLogService.swift

Change line 8 from:
```swift
var isEnabled = true
```
to:
```swift
#if DEBUG
var isEnabled = true
#else
var isEnabled = false
#endif
```

### Step 3: Remove VPN reference from DIALClient.swift

Change line 26 from:
```swift
return "Network error: \(err.localizedDescription). Make sure VPN is connected."
```
to:
```swift
return "Network error: \(err.localizedDescription)"
```

### Step 4: Fix SettingsViewModel.swift references to Constants.DIAL

Change lines 7–8 in `MyTranslate/ViewModels/SettingsViewModel.swift` from:
```swift
var endpoint = Constants.DIAL.defaultEndpoint
var model = Constants.DIAL.defaultModel
```
to:
```swift
var endpoint = Constants.AI.defaultEndpoint
var model = Constants.AI.defaultModel
```

Also fix `UserSettings.swift` lines 17–18 from:
```swift
endpoint: String = Constants.DIAL.defaultEndpoint,
model: String = Constants.DIAL.defaultModel,
```
to:
```swift
endpoint: String = Constants.AI.defaultEndpoint,
model: String = Constants.AI.defaultModel,
```

### Step 5: Build to verify

```bash
xcodebuild -project MyTranslate.xcodeproj -scheme MyTranslate -configuration Debug build 2>&1 | grep -E "error:|BUILD (SUCCEEDED|FAILED)" | tail -10
```

Expected: `BUILD SUCCEEDED`

### Step 6: Commit

```bash
git add MyTranslate/Utilities/Constants.swift \
        MyTranslate/Services/DebugLogService.swift \
        MyTranslate/Services/DIALClient.swift \
        MyTranslate/ViewModels/SettingsViewModel.swift \
        MyTranslate/Models/UserSettings.swift
git commit -m "fix: apply security audit — clear EPAM defaults, disable debug log in Release, remove VPN message"
```

---

## Task 2: Create AIProvider Enum

**Files:**
- Create: `MyTranslate/Services/AIProvider.swift`

### Step 1: Create the file

```swift
import Foundation

enum AIProvider: String, CaseIterable, Codable {
    case dial = "DIAL"
    case openAI = "OpenAI"
    case gemini = "Gemini"
    case ollama = "Ollama"
    case anthropic = "Anthropic"

    var displayName: String { rawValue }

    var defaultEndpoint: String {
        switch self {
        case .dial:       return ""
        case .openAI:     return "https://api.openai.com/v1"
        case .gemini:     return "https://generativelanguage.googleapis.com/v1beta/openai"
        case .ollama:     return "http://localhost:11434/v1"
        case .anthropic:  return "https://api.anthropic.com/v1"
        }
    }

    var defaultModel: String {
        switch self {
        case .dial:       return ""
        case .openAI:     return "gpt-4o"
        case .gemini:     return "gemini-2.0-flash"
        case .ollama:     return "llama3.2"
        case .anthropic:  return "claude-opus-4-6"
        }
    }

    /// Detect provider from endpoint URL for backward compatibility with existing saved settings.
    static func detect(from endpoint: String) -> AIProvider {
        if endpoint.contains("api.openai.com") { return .openAI }
        if endpoint.contains("googleapis.com") { return .gemini }
        if endpoint.contains("anthropic.com") { return .anthropic }
        if endpoint.contains("localhost") || endpoint.contains("127.0.0.1") { return .ollama }
        return .dial
    }
}
```

### Step 2: Build to verify

```bash
xcodebuild -project MyTranslate.xcodeproj -scheme MyTranslate -configuration Debug build 2>&1 | grep -E "error:|BUILD (SUCCEEDED|FAILED)" | tail -10
```

### Step 3: Commit

```bash
git add MyTranslate/Services/AIProvider.swift
git commit -m "feat: add AIProvider enum with defaults for all 5 providers"
```

---

## Task 3: Create AIClientProtocol

**Files:**
- Create: `MyTranslate/Services/AIClientProtocol.swift`

### Step 1: Create the file

```swift
import Foundation

/// Common interface for all AI provider clients.
/// Both implementations are actors (Sendable) so this protocol is safe to use
/// as `any AIClientProtocol` across actor boundaries.
protocol AIClientProtocol: Sendable {
    func chatCompletion(
        endpoint: String,
        apiKey: String,
        model: String,
        messages: [ChatMessage],
        temperature: Double,
        maxTokens: Int,
        jsonMode: Bool
    ) async throws -> String

    nonisolated func streamChatCompletion(
        endpoint: String,
        apiKey: String,
        model: String,
        messages: [ChatMessage],
        temperature: Double,
        maxTokens: Int
    ) -> AsyncThrowingStream<String, Error>
}
```

> Note: `ChatMessage` is currently defined in `DIALClient.swift`. In Task 4 it moves to `OpenAICompatibleClient.swift`. It must remain visible to `AIClientProtocol` — it will stay in the same module so this is fine.

### Step 2: Build to verify

### Step 3: Commit

```bash
git add MyTranslate/Services/AIClientProtocol.swift
git commit -m "feat: add AIClientProtocol for provider-agnostic AI client interface"
```

---

## Task 4: Create OpenAICompatibleClient (from DIALClient)

**Files:**
- Create: `MyTranslate/Services/OpenAICompatibleClient.swift`
- Delete: `MyTranslate/Services/DIALClient.swift` (after migrating all content)

### Step 1: Create OpenAICompatibleClient.swift

This is a refactored version of `DIALClient.swift` that:
- Accepts `AIProvider` to determine URL pattern and auth header
- Conforms to `AIClientProtocol`
- Updates `Constants.DIAL.apiVersion` reference to `Constants.AI.apiVersion`

```swift
import Foundation

enum AIClientError: LocalizedError {
    case noAPIKey
    case invalidURL
    case httpError(statusCode: Int, body: String)
    case decodingError(String)
    case networkError(Error)
    case noContent

    var errorDescription: String? {
        switch self {
        case .noAPIKey:
            return "API key is not configured. Please set it in Settings."
        case .invalidURL:
            return "Invalid API endpoint URL."
        case .httpError(let code, let body):
            return "HTTP \(code): \(body)"
        case .decodingError(let msg):
            return "Failed to decode response: \(msg)"
        case .networkError(let err):
            return "Network error: \(err.localizedDescription)"
        case .noContent:
            return "Empty response from AI."
        }
    }
}

// Keep ChatMessage here so it's accessible across the module.
struct ChatMessage: Codable, Sendable {
    let role: String
    let content: String
}

struct ChatCompletionRequest: Codable {
    let model: String
    let messages: [ChatMessage]
    let temperature: Double?
    let max_tokens: Int?
    let stream: Bool?
    let response_format: ResponseFormat?

    struct ResponseFormat: Codable {
        let type: String
    }
}

struct ChatCompletionResponse: Codable {
    let choices: [Choice]

    struct Choice: Codable {
        let message: MessageContent
        let finish_reason: String?
    }

    struct MessageContent: Codable {
        let role: String?
        let content: String?
    }
}

actor OpenAICompatibleClient: AIClientProtocol {
    private let provider: AIProvider
    private let session: URLSession

    init(provider: AIProvider = .openAI) {
        self.provider = provider
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 120
        self.session = URLSession(configuration: config)
    }

    func chatCompletion(
        endpoint: String,
        apiKey: String,
        model: String,
        messages: [ChatMessage],
        temperature: Double = 0.3,
        maxTokens: Int = 4000,
        jsonMode: Bool = false
    ) async throws -> String {
        guard !apiKey.isEmpty || provider == .ollama else { throw AIClientError.noAPIKey }

        let url = try buildURL(endpoint: endpoint, model: model)
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        applyAuthHeader(&request, apiKey: apiKey)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body = ChatCompletionRequest(
            model: model,
            messages: messages,
            temperature: temperature,
            max_tokens: maxTokens,
            stream: false,
            response_format: jsonMode ? .init(type: "json_object") : nil
        )
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await performRequest(request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIClientError.networkError(URLError(.badServerResponse))
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw AIClientError.httpError(statusCode: httpResponse.statusCode, body: body)
        }

        let completion = try JSONDecoder().decode(ChatCompletionResponse.self, from: data)
        guard let content = completion.choices.first?.message.content, !content.isEmpty else {
            throw AIClientError.noContent
        }

        return cleanJSONWrapper(content)
    }

    nonisolated func streamChatCompletion(
        endpoint: String,
        apiKey: String,
        model: String,
        messages: [ChatMessage],
        temperature: Double = 0.7,
        maxTokens: Int = 2000
    ) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    guard !apiKey.isEmpty || self.provider == .ollama else {
                        continuation.finish(throwing: AIClientError.noAPIKey)
                        return
                    }
                    let url = try self.buildURL(endpoint: endpoint, model: model)
                    var request = URLRequest(url: url)
                    request.httpMethod = "POST"
                    self.applyAuthHeader(&request, apiKey: apiKey)
                    request.setValue("application/json", forHTTPHeaderField: "Content-Type")

                    let body = ChatCompletionRequest(
                        model: model,
                        messages: messages,
                        temperature: temperature,
                        max_tokens: maxTokens,
                        stream: true,
                        response_format: nil
                    )
                    request.httpBody = try JSONEncoder().encode(body)

                    let (bytes, response) = try await self.session.bytes(for: request)

                    if let httpResponse = response as? HTTPURLResponse,
                       !(200...299).contains(httpResponse.statusCode) {
                        continuation.finish(throwing: AIClientError.httpError(
                            statusCode: httpResponse.statusCode,
                            body: "Stream error"
                        ))
                        return
                    }

                    for try await line in bytes.lines {
                        guard line.hasPrefix("data: ") else { continue }
                        let payload = String(line.dropFirst(6))
                        if payload == "[DONE]" { break }

                        guard let data = payload.data(using: .utf8) else { continue }
                        if let chunk = try? JSONDecoder().decode(StreamChunk.self, from: data),
                           let delta = chunk.choices.first?.delta.content {
                            continuation.yield(delta)
                        }
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: AIClientError.networkError(error))
                }
            }
        }
    }

    // MARK: - Private

    private nonisolated func buildURL(endpoint: String, model: String) throws -> URL {
        let urlString: String
        switch provider {
        case .dial:
            urlString = "\(endpoint)/openai/deployments/\(model)/chat/completions?api-version=\(Constants.AI.apiVersion)"
        case .openAI, .gemini, .ollama:
            urlString = "\(endpoint)/chat/completions"
        case .anthropic:
            // Anthropic native is handled by AnthropicClient; this is a fallback.
            urlString = "\(endpoint)/chat/completions"
        }
        guard let url = URL(string: urlString) else { throw AIClientError.invalidURL }
        return url
    }

    private nonisolated func applyAuthHeader(_ request: inout URLRequest, apiKey: String) {
        switch provider {
        case .dial:
            request.setValue(apiKey, forHTTPHeaderField: "api-key")
        case .openAI, .gemini, .anthropic:
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        case .ollama:
            if !apiKey.isEmpty {
                request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
            }
        }
    }

    private func performRequest(_ request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(for: request)
        } catch {
            throw AIClientError.networkError(error)
        }
    }

    private nonisolated func cleanJSONWrapper(_ content: String) -> String {
        var cleaned = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```json") {
            cleaned = String(cleaned.dropFirst(7))
        } else if cleaned.hasPrefix("```") {
            cleaned = String(cleaned.dropFirst(3))
        }
        if cleaned.hasSuffix("```") {
            cleaned = String(cleaned.dropLast(3))
        }
        cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        if let start = cleaned.firstIndex(of: "{"),
           let end = cleaned.lastIndex(of: "}") {
            cleaned = String(cleaned[start...end])
        }
        return cleaned
    }
}

private struct StreamChunk: Codable {
    let choices: [StreamChoice]
    struct StreamChoice: Codable {
        let delta: Delta
    }
    struct Delta: Codable {
        let content: String?
    }
}
```

> **Important:** `ChatCompletionRequest` now includes `model` field (OpenAI requires it in body; DIAL/Azure ignores it). This is safe.

### Step 2: Update DIALClient.swift

Now that `OpenAICompatibleClient` exists, update `DIALClient.swift` to become a thin typealias for backward compatibility while we migrate callers:

Replace the **entire** `DIALClient.swift` with:

```swift
import Foundation

// Backward-compatibility typealias: replaced by OpenAICompatibleClient.
// Will be removed after all callers are updated.
typealias DIALClient = OpenAICompatibleClient
typealias DIALError = AIClientError
```

This lets the rest of the codebase (`SettingsViewModel`, `AIService`) still compile before we update them in later tasks.

### Step 3: Build to verify

```bash
xcodebuild -project MyTranslate.xcodeproj -scheme MyTranslate -configuration Debug build 2>&1 | grep -E "error:|BUILD (SUCCEEDED|FAILED)" | tail -10
```

### Step 4: Commit

```bash
git add MyTranslate/Services/OpenAICompatibleClient.swift \
        MyTranslate/Services/DIALClient.swift
git commit -m "feat: add OpenAICompatibleClient for DIAL/OpenAI/Gemini/Ollama"
```

---

## Task 5: Create AnthropicClient

**Files:**
- Create: `MyTranslate/Services/AnthropicClient.swift`

### Step 1: Create the file

The Anthropic Messages API differs from OpenAI:
- URL: `{endpoint}/messages`
- Auth: `x-api-key: {key}` + `anthropic-version: 2023-06-01`
- Request: `system` is a top-level string, not a message in the array
- Response: `content[0].text` (not `choices[0].message.content`)
- Streaming: `content_block_delta` events with `delta.text`

```swift
import Foundation

actor AnthropicClient: AIClientProtocol {
    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 120
        self.session = URLSession(configuration: config)
    }

    func chatCompletion(
        endpoint: String,
        apiKey: String,
        model: String,
        messages: [ChatMessage],
        temperature: Double = 0.3,
        maxTokens: Int = 4000,
        jsonMode: Bool = false
    ) async throws -> String {
        guard !apiKey.isEmpty else { throw AIClientError.noAPIKey }

        let url = try buildURL(endpoint: endpoint)
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let (systemPrompt, userMessages) = extractSystem(from: messages)
        let body = AnthropicRequest(
            model: model,
            max_tokens: maxTokens,
            temperature: temperature,
            system: systemPrompt.isEmpty ? nil : systemPrompt,
            messages: userMessages,
            stream: false
        )
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await performRequest(request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIClientError.networkError(URLError(.badServerResponse))
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw AIClientError.httpError(statusCode: httpResponse.statusCode, body: body)
        }

        let completion = try JSONDecoder().decode(AnthropicResponse.self, from: data)
        guard let text = completion.content.first?.text, !text.isEmpty else {
            throw AIClientError.noContent
        }
        return cleanJSONWrapper(text)
    }

    nonisolated func streamChatCompletion(
        endpoint: String,
        apiKey: String,
        model: String,
        messages: [ChatMessage],
        temperature: Double = 0.7,
        maxTokens: Int = 2000
    ) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    guard !apiKey.isEmpty else {
                        continuation.finish(throwing: AIClientError.noAPIKey)
                        return
                    }
                    let url = try self.buildURL(endpoint: endpoint)
                    var request = URLRequest(url: url)
                    request.httpMethod = "POST"
                    request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
                    request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
                    request.setValue("application/json", forHTTPHeaderField: "Content-Type")

                    let (systemPrompt, userMessages) = self.extractSystem(from: messages)
                    let body = AnthropicRequest(
                        model: model,
                        max_tokens: maxTokens,
                        temperature: temperature,
                        system: systemPrompt.isEmpty ? nil : systemPrompt,
                        messages: userMessages,
                        stream: true
                    )
                    request.httpBody = try JSONEncoder().encode(body)

                    let (bytes, response) = try await self.session.bytes(for: request)

                    if let httpResponse = response as? HTTPURLResponse,
                       !(200...299).contains(httpResponse.statusCode) {
                        continuation.finish(throwing: AIClientError.httpError(
                            statusCode: httpResponse.statusCode,
                            body: "Stream error"
                        ))
                        return
                    }

                    for try await line in bytes.lines {
                        guard line.hasPrefix("data: ") else { continue }
                        let payload = String(line.dropFirst(6))
                        guard let data = payload.data(using: .utf8) else { continue }
                        if let event = try? JSONDecoder().decode(AnthropicStreamEvent.self, from: data),
                           event.type == "content_block_delta",
                           let text = event.delta?.text {
                            continuation.yield(text)
                        }
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: AIClientError.networkError(error))
                }
            }
        }
    }

    // MARK: - Private

    private nonisolated func buildURL(endpoint: String) throws -> URL {
        let urlString = "\(endpoint)/messages"
        guard let url = URL(string: urlString) else { throw AIClientError.invalidURL }
        return url
    }

    /// Separates system message from the messages array.
    /// Anthropic requires system as a top-level field, not a message.
    private nonisolated func extractSystem(from messages: [ChatMessage]) -> (String, [ChatMessage]) {
        let system = messages.filter { $0.role == "system" }.map { $0.content }.joined(separator: "\n")
        let rest = messages.filter { $0.role != "system" }
        return (system, rest)
    }

    private func performRequest(_ request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(for: request)
        } catch {
            throw AIClientError.networkError(error)
        }
    }

    private nonisolated func cleanJSONWrapper(_ content: String) -> String {
        var cleaned = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```json") { cleaned = String(cleaned.dropFirst(7)) }
        else if cleaned.hasPrefix("```") { cleaned = String(cleaned.dropFirst(3)) }
        if cleaned.hasSuffix("```") { cleaned = String(cleaned.dropLast(3)) }
        cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        if let start = cleaned.firstIndex(of: "{"), let end = cleaned.lastIndex(of: "}") {
            cleaned = String(cleaned[start...end])
        }
        return cleaned
    }
}

// MARK: - Codable models

private struct AnthropicRequest: Codable {
    let model: String
    let max_tokens: Int
    let temperature: Double
    let system: String?
    let messages: [ChatMessage]
    let stream: Bool
}

private struct AnthropicResponse: Codable {
    let content: [ContentBlock]

    struct ContentBlock: Codable {
        let type: String
        let text: String?
    }
}

private struct AnthropicStreamEvent: Codable {
    let type: String
    let delta: Delta?

    struct Delta: Codable {
        let type: String?
        let text: String?
    }
}
```

### Step 2: Build to verify

### Step 3: Commit

```bash
git add MyTranslate/Services/AnthropicClient.swift
git commit -m "feat: add AnthropicClient for native /v1/messages API"
```

---

## Task 6: Update UserSettings to Store Provider

**Files:**
- Modify: `MyTranslate/Models/UserSettings.swift`

### Step 1: Add provider field

Replace the entire file:

```swift
import Foundation
import SwiftData

@Model
final class UserSettings {
    var apiKey: String
    var endpoint: String
    var model: String
    var provider: String  // AIProvider.rawValue; empty = auto-detect from endpoint
    var sourceLanguageCode: String
    var targetLanguageCode: String
    var ttsEnabled: Bool
    var ttsRate: Float
    var createdAt: Date

    init(
        apiKey: String = "",
        endpoint: String = Constants.AI.defaultEndpoint,
        model: String = Constants.AI.defaultModel,
        provider: String = AIProvider.openAI.rawValue,
        sourceLanguageCode: String = "en",
        targetLanguageCode: String = "ru",
        ttsEnabled: Bool = true,
        ttsRate: Float = 0.5
    ) {
        self.apiKey = apiKey
        self.endpoint = endpoint
        self.model = model
        self.provider = provider
        self.sourceLanguageCode = sourceLanguageCode
        self.targetLanguageCode = targetLanguageCode
        self.ttsEnabled = ttsEnabled
        self.ttsRate = ttsRate
        self.createdAt = Date()
    }

    /// Resolved provider — auto-detects from endpoint for existing saved settings
    /// that pre-date the provider field.
    var aiProvider: AIProvider {
        if let p = AIProvider(rawValue: provider) { return p }
        return AIProvider.detect(from: endpoint)
    }
}
```

> SwiftData handles adding a new property with a default value gracefully (lightweight migration). Existing stored records will read `provider` as `""`, which triggers `aiProvider` to auto-detect from the saved endpoint — preserving backward compatibility.

### Step 2: Build to verify

### Step 3: Commit

```bash
git add MyTranslate/Models/UserSettings.swift
git commit -m "feat: add provider field to UserSettings with auto-detection fallback"
```

---

## Task 7: Update AIService to Use Factory Pattern

**Files:**
- Modify: `MyTranslate/Services/AIService.swift`

### Step 1: Replace the entire file

Key changes:
- Remove hardcoded `private let client = DIALClient()`
- Add private `makeClient(for:)` factory method
- Add `provider: String` parameter to all three public methods

```swift
import Foundation

@MainActor @Observable
final class AIService {
    private let debug = DebugLogService.shared

    var isTranslating = false
    var isGeneratingExercises = false
    var error: String?

    // MARK: - Factory

    private func makeClient(for provider: AIProvider) -> any AIClientProtocol {
        switch provider {
        case .anthropic:
            return AnthropicClient()
        default:
            return OpenAICompatibleClient(provider: provider)
        }
    }

    // MARK: - Public API

    func translate(
        text: String,
        sourceLanguage: String,
        targetLanguage: String,
        endpoint: String,
        apiKey: String,
        model: String,
        provider: AIProvider,
        includeMorphology: Bool = true,
        includeGrammar: Bool = true
    ) async throws -> TranslationResponse {
        isTranslating = true
        error = nil
        defer { isTranslating = false }

        let systemPrompt = AIPrompts.translationSystem(
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage,
            includeMorphology: includeMorphology,
            includeGrammar: includeGrammar
        )

        let messages = [
            ChatMessage(role: "system", content: systemPrompt),
            ChatMessage(role: "user", content: text)
        ]

        debug.log("Translating: \"\(text.prefix(80))\" (\(sourceLanguage) → \(targetLanguage))", level: .request)
        debug.log("Provider: \(provider.displayName), Model: \(model), JSON mode: true", level: .info)

        let responseText: String
        do {
            responseText = try await makeClient(for: provider).chatCompletion(
                endpoint: endpoint,
                apiKey: apiKey,
                model: model,
                messages: messages,
                temperature: Constants.AI.translationTemperature,
                maxTokens: Constants.AI.maxTranslationTokens,
                jsonMode: true
            )
        } catch {
            debug.log("API error: \(error.localizedDescription)", level: .error)
            throw error
        }

        debug.log("Raw response (\(responseText.count) chars):\n\(responseText.prefix(500))", level: .response)

        guard let data = responseText.data(using: .utf8) else {
            debug.log("Invalid UTF-8 in response", level: .error)
            throw AIClientError.decodingError("Invalid UTF-8 response")
        }

        do {
            let result = try JSONDecoder().decode(TranslationResponse.self, from: data)
            debug.log("Parsed OK: translation=\"\(result.translation.prefix(60))\"", level: .info)
            return result
        } catch {
            debug.log("JSON decode error: \(error)", level: .error)
            throw AIClientError.decodingError("Parse error. Raw: \(String(responseText.prefix(500)))")
        }
    }

    func discussionStream(
        messages: [ChatMessage],
        sourceText: String,
        translation: String,
        sourceLanguage: String,
        targetLanguage: String,
        endpoint: String,
        apiKey: String,
        model: String,
        provider: AIProvider
    ) -> AsyncThrowingStream<String, Error> {
        let systemPrompt = AIPrompts.discussionSystem(
            sourceText: sourceText,
            translation: translation,
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage
        )

        var allMessages = [ChatMessage(role: "system", content: systemPrompt)]
        allMessages.append(contentsOf: messages)

        debug.log("Discussion stream: \(messages.count) messages, provider: \(provider.displayName)", level: .request)

        return makeClient(for: provider).streamChatCompletion(
            endpoint: endpoint,
            apiKey: apiKey,
            model: model,
            messages: allMessages,
            temperature: Constants.AI.discussionTemperature,
            maxTokens: Constants.AI.maxDiscussionTokens
        )
    }

    func generateExercises(
        words: [String],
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
            words: words,
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage
        )

        let messages = [
            ChatMessage(role: "system", content: systemPrompt),
            ChatMessage(role: "user", content: "Generate exercises for: \(words.joined(separator: ", "))")
        ]

        debug.log("Generating exercises for: \(words.joined(separator: ", ")), provider: \(provider.displayName)", level: .request)

        let responseText = try await makeClient(for: provider).chatCompletion(
            endpoint: endpoint,
            apiKey: apiKey,
            model: model,
            messages: messages,
            temperature: Constants.AI.exerciseTemperature,
            maxTokens: Constants.AI.maxExerciseTokens,
            jsonMode: true
        )

        debug.log("Exercise response (\(responseText.count) chars):\n\(responseText.prefix(300))", level: .response)

        guard let data = responseText.data(using: .utf8) else {
            throw AIClientError.decodingError("Invalid UTF-8 response")
        }

        return try JSONDecoder().decode(ExerciseSetResponse.self, from: data)
    }
}
```

### Step 2: Build to verify

There will be build errors in callers (`TranslatorViewModel`, `DiscussionViewModel`, `ExerciseViewModel`) because they're missing the new `provider:` argument. This is expected — fix in Task 8.

### Step 3: Fix TranslatorViewModel.swift

In `MyTranslate/ViewModels/TranslatorViewModel.swift`, update the `translate` call (line 54) to add `provider: settings.aiProvider`:

```swift
let response = try await aiService.translate(
    text: sourceText,
    sourceLanguage: sourceName,
    targetLanguage: targetName,
    endpoint: settings.endpoint,
    apiKey: settings.apiKey,
    model: settings.model,
    provider: settings.aiProvider,   // ADD THIS LINE
    includeMorphology: true,
    includeGrammar: true
)
```

### Step 4: Fix DiscussionViewModel.swift

Read the file first, then add `provider: settings.aiProvider` to the `discussionStream(...)` call. The settings object is passed from the view — check how it's called and ensure `settings: UserSettings` is available in the method signature.

```bash
# Read the file to find the exact call site
cat MyTranslate/ViewModels/DiscussionViewModel.swift
```

Add `provider: settings.aiProvider` to the `aiService.discussionStream(...)` call.

### Step 5: Fix ExerciseViewModel.swift

Same pattern — add `provider: settings.aiProvider` to the `generateExercises` call.

```bash
cat MyTranslate/ViewModels/ExerciseViewModel.swift
```

### Step 6: Build to verify (no errors expected now)

### Step 7: Commit

```bash
git add MyTranslate/Services/AIService.swift \
        MyTranslate/ViewModels/TranslatorViewModel.swift \
        MyTranslate/ViewModels/DiscussionViewModel.swift \
        MyTranslate/ViewModels/ExerciseViewModel.swift
git commit -m "feat: AIService factory pattern — dispatch to correct client per provider"
```

---

## Task 8: Update SettingsViewModel + SettingsView

**Files:**
- Modify: `MyTranslate/ViewModels/SettingsViewModel.swift`
- Modify: `MyTranslate/Views/Settings/SettingsView.swift`

### Step 1: Update SettingsViewModel.swift

Replace the entire file:

```swift
import Foundation
import SwiftData

@MainActor @Observable
final class SettingsViewModel {
    var apiKey = ""
    var endpoint = Constants.AI.defaultEndpoint
    var model = Constants.AI.defaultModel
    var provider: AIProvider = .openAI
    var sourceLanguageCode = "en"
    var targetLanguageCode = "ru"
    var ttsEnabled = true
    var ttsRate: Float = 0.5
    var isTesting = false
    var testResult: String?

    func loadSettings(modelContext: ModelContext) {
        let descriptor = FetchDescriptor<UserSettings>()
        if let settings = try? modelContext.fetch(descriptor).first {
            apiKey = settings.apiKey
            endpoint = settings.endpoint
            model = settings.model
            provider = settings.aiProvider
            sourceLanguageCode = settings.sourceLanguageCode
            targetLanguageCode = settings.targetLanguageCode
            ttsEnabled = settings.ttsEnabled
            ttsRate = settings.ttsRate
        }
    }

    func saveSettings(modelContext: ModelContext) {
        let descriptor = FetchDescriptor<UserSettings>()
        let settings: UserSettings

        if let existing = try? modelContext.fetch(descriptor).first {
            settings = existing
        } else {
            settings = UserSettings()
            modelContext.insert(settings)
        }

        settings.apiKey = apiKey
        settings.endpoint = endpoint
        settings.model = model
        settings.provider = provider.rawValue
        settings.sourceLanguageCode = sourceLanguageCode
        settings.targetLanguageCode = targetLanguageCode
        settings.ttsEnabled = ttsEnabled
        settings.ttsRate = ttsRate
        try? modelContext.save()
    }

    /// Called when user picks a different provider — auto-fills endpoint and model defaults.
    func applyProviderDefaults() {
        endpoint = provider.defaultEndpoint
        model = provider.defaultModel
    }

    func testConnection() async {
        isTesting = true
        testResult = nil

        let client: any AIClientProtocol
        switch provider {
        case .anthropic:
            client = AnthropicClient()
        default:
            client = OpenAICompatibleClient(provider: provider)
        }

        let messages = [
            ChatMessage(role: "user", content: "Say 'Connection successful' in exactly those words.")
        ]

        do {
            let result = try await client.chatCompletion(
                endpoint: endpoint,
                apiKey: apiKey,
                model: model,
                messages: messages,
                temperature: 0,
                maxTokens: 50,
                jsonMode: false
            )
            testResult = "Connected! Response: \(result.prefix(100))"
        } catch {
            testResult = "Failed: \(error.localizedDescription)"
        }

        isTesting = false
    }

    func getSettings(modelContext: ModelContext) -> UserSettings {
        let descriptor = FetchDescriptor<UserSettings>()
        if let existing = try? modelContext.fetch(descriptor).first {
            return existing
        }
        let settings = UserSettings()
        modelContext.insert(settings)
        try? modelContext.save()
        return settings
    }
}
```

### Step 2: Update SettingsView.swift

Replace the entire file:

```swift
import SwiftUI
import SwiftData

struct SettingsView: View {
    @Bindable var viewModel: SettingsViewModel
    @Environment(\.modelContext) private var modelContext

    private let languageService = LanguageService.shared

    var body: some View {
        Form {
            Section("AI Provider") {
                Picker("Provider", selection: $viewModel.provider) {
                    ForEach(AIProvider.allCases, id: \.self) { p in
                        Text(p.displayName).tag(p)
                    }
                }
                .onChange(of: viewModel.provider) {
                    viewModel.applyProviderDefaults()
                }

                SecureField("API Key", text: $viewModel.apiKey)
                TextField("Endpoint", text: $viewModel.endpoint)
                TextField("Model", text: $viewModel.model)

                HStack {
                    Button("Test Connection") {
                        Task { await viewModel.testConnection() }
                    }
                    .disabled((viewModel.apiKey.isEmpty && viewModel.provider != .ollama) || viewModel.isTesting)

                    if viewModel.isTesting {
                        ProgressView()
                            .controlSize(.small)
                    }

                    if let result = viewModel.testResult {
                        Text(result)
                            .font(.caption)
                            .foregroundStyle(result.hasPrefix("Connected") ? .green : .red)
                    }
                }
            }

            Section("Languages") {
                Picker("Default Source Language", selection: $viewModel.sourceLanguageCode) {
                    ForEach(languageService.supportedLanguages) { lang in
                        Text(lang.name).tag(lang.code)
                    }
                }
                Picker("Default Target Language", selection: $viewModel.targetLanguageCode) {
                    ForEach(languageService.supportedLanguages) { lang in
                        Text(lang.name).tag(lang.code)
                    }
                }
            }

            Section("Text-to-Speech") {
                Toggle("Enable TTS", isOn: $viewModel.ttsEnabled)
                Slider(value: $viewModel.ttsRate, in: 0.1...1.0, step: 0.1) {
                    Text("Speech Rate: \(viewModel.ttsRate, specifier: "%.1f")")
                }
                Button("Test TTS") {
                    TTSService.shared.speak(text: "Hello, this is a test.", languageCode: "en", rate: viewModel.ttsRate)
                }
            }

            Section {
                HStack {
                    Spacer()
                    Button("Save Settings") {
                        viewModel.saveSettings(modelContext: modelContext)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(maxWidth: 600)
        .onAppear {
            viewModel.loadSettings(modelContext: modelContext)
        }
    }
}
```

### Step 3: Build to verify

### Step 4: Delete DIALClient.swift

The backward-compat typealias file is no longer needed:

```bash
rm /Users/a_marmuzevich/work/prj.mal.all/my-translator/MyTranslate/Services/DIALClient.swift
```

Then remove the file from the Xcode project. In Xcode: right-click `DIALClient.swift` → Delete → Move to Trash.

> Alternatively, if you can't open Xcode, keep the typealias file — it's harmless and will be cleaned up later.

### Step 5: Build to verify (final clean build)

### Step 6: Commit

```bash
git add MyTranslate/ViewModels/SettingsViewModel.swift \
        MyTranslate/Views/Settings/SettingsView.swift
git commit -m "feat: add provider picker to Settings with auto-fill defaults"
```

---

## Task 9: Update Audit Doc and CLAUDE.md

**Files:**
- Modify: `docs/SECURITY_AUDIT.md`
- Modify: `CLAUDE.md`

### Step 1: Update SECURITY_AUDIT.md

Add a "Fixed" section at the top noting the critical issue is resolved and the minor recommendations were addressed.

### Step 2: Update CLAUDE.md

The `Constants.DIAL` reference is now `Constants.AI`. Update the DIAL API Configuration section to note that the app is now multi-provider and that `Constants.DIAL` was renamed to `Constants.AI`.

### Step 3: Commit

```bash
git add docs/SECURITY_AUDIT.md CLAUDE.md
git commit -m "docs: mark security audit issues as fixed, update CLAUDE.md for multi-provider"
```

---

## Done

At this point:
- All security audit issues are resolved
- DIAL, OpenAI, Gemini, Ollama all work via `OpenAICompatibleClient`
- Anthropic works via `AnthropicClient` with native `/v1/messages` API
- Provider picker in Settings auto-fills sensible defaults
- Existing DIAL users' settings auto-migrate via endpoint detection
