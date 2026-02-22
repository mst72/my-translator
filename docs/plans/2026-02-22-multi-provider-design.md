# Multi-Provider AI Support + Security Fixes — Design

**Date:** 2026-02-22
**Status:** Approved

---

## Overview

Two goals:
1. Fix security issues identified in pre-release audit
2. Add multi-provider AI support: DIAL, OpenAI, Gemini, Ollama, Anthropic

---

## Security Fixes

### Constants.swift
- `defaultEndpoint`: `"https://ai-proxy.lab.epam.com"` → `""`
- `defaultModel`: `"claude-sonnet-4-5@20250929"` → `"gpt-4o"`

### DebugLogService.swift
- `isEnabled`: `true` → `#if DEBUG true #else false #endif`

### DIALClient.swift (networkError message)
- Remove "Make sure VPN is connected" — reveals EPAM VPN requirement to public users

---

## Multi-Provider Architecture

### Approach: Protocol + Adapters

**New files:**
- `AIProvider.swift` — enum with 5 providers, default endpoints and models
- `AIClientProtocol.swift` — protocol defining `chatCompletion` and `streamChatCompletion`
- `OpenAICompatibleClient.swift` — renamed DIALClient, handles DIAL/OpenAI/Gemini/Ollama
- `AnthropicClient.swift` — native `/v1/messages` API with different request/response format

**Modified files:**
- `UserSettings.swift` — add `provider: String` field (String for SwiftData compatibility)
- `AIService.swift` — factory method to create correct client based on provider
- `Constants.swift` — remove EPAM-specific values
- `DebugLogService.swift` — Release guard for logging

### Provider Configuration

| Provider | Default Endpoint | Default Model | Auth Header |
|----------|-----------------|---------------|-------------|
| DIAL | `""` | `""` | `api-key: {key}` |
| OpenAI | `https://api.openai.com/v1` | `gpt-4o` | `Authorization: Bearer {key}` |
| Gemini | `https://generativelanguage.googleapis.com/v1beta/openai` | `gemini-2.0-flash` | `Authorization: Bearer {key}` |
| Ollama | `http://localhost:11434/v1` | `llama3.2` | none (Bearer if key set) |
| Anthropic | `https://api.anthropic.com/v1` | `claude-opus-4-6` | `x-api-key: {key}` + `anthropic-version: 2023-06-01` |

### URL Patterns

| Provider | URL Pattern |
|----------|-------------|
| DIAL | `{endpoint}/openai/deployments/{model}/chat/completions?api-version=2024-02-01` |
| OpenAI | `{endpoint}/chat/completions` |
| Gemini | `{endpoint}/chat/completions` |
| Ollama | `{endpoint}/chat/completions` |
| Anthropic | `{endpoint}/messages` |

### Anthropic Special Cases

The native Anthropic API differs from OpenAI-compatible:

**Request:** `system` prompt is a separate top-level parameter, not a message in the array.
`AnthropicClient` will extract `{role: "system"}` from the messages array automatically.

**Response:** `content[0].text` instead of `choices[0].message.content`

**Streaming:** SSE events with `content_block_delta` type, `delta.text` field (instead of `choices[0].delta.content`)

**Required headers:** `x-api-key: {key}`, `anthropic-version: 2023-06-01`

### AIService Factory

```swift
private func makeClient(provider: AIProvider) -> any AIClientProtocol {
    switch provider {
    case .anthropic: return AnthropicClient()
    default: return OpenAICompatibleClient(provider: provider)
    }
}
```

### UserSettings Change

Add `provider: String = AIProvider.openAI.rawValue`. Stored as String for SwiftData compatibility (same pattern as existing language codes).

---

## Files to Create/Modify

| File | Action |
|------|--------|
| `Services/AIClientProtocol.swift` | Create |
| `Services/AIProvider.swift` | Create |
| `Services/OpenAICompatibleClient.swift` | Create (from DIALClient) |
| `Services/AnthropicClient.swift` | Create |
| `Services/DIALClient.swift` | Delete |
| `Services/AIService.swift` | Modify |
| `Models/UserSettings.swift` | Modify |
| `Utilities/Constants.swift` | Modify |
| `Services/DebugLogService.swift` | Modify |
| `docs/SECURITY_AUDIT.md` | Update (mark fixed) |
