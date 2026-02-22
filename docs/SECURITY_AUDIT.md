# Security & Pre-Release Audit Report
**Date:** 2026-02-22
**Auditor:** Gemini CLI

This document outlines potential security risks, sensitive data leaks, and configuration issues identified during a pre-release scan of the `MyTranslate` codebase.

## ✅ Fixed (2026-02-22)

All issues from this audit have been resolved:

- **Critical #1 (Internal Endpoint):** `Constants.DIAL.defaultEndpoint` cleared to `""`. Renamed `Constants.DIAL` → `Constants.AI`. No internal endpoints remain in source.
- **Minor #1 (Default Model):** Cleared to `""` for DIAL; each provider now has its own sensible default via `AIProvider.defaultModel`.
- **Minor #2 (Debug Logging):** `DebugLogService.isEnabled` guarded by `#if DEBUG` — disabled in Release builds.
- **Bonus:** Added multi-provider support (OpenAI, Gemini, Ollama, Anthropic native) to make the app usable without any corporate proxy/VPN.

## 🚨 Critical Issues (Historical)

### 1. Internal Infrastructure Leak
*   **File:** `MyTranslate/Utilities/Constants.swift`
*   **Location:** `Constants.AI.defaultEndpoint` (formerly `Constants.DIAL.defaultEndpoint`)
*   **Issue:** The default endpoint was hardcoded to an internal corporate domain.
*   **Risk:** This exposes internal infrastructure domain names. While likely inaccessible from the public internet, it can reveal internal network topology and looks unprofessional in a public repository.
*   **Recommendation:** Change this value to a generic placeholder (e.g., `""` or `https://api.openai.com/v1`) or a public example endpoint.

## ✅ Passed Checks

### 1. Secret Scanning
*   **Status:** Pass
*   **Details:** A scan for common API key patterns ( `sk-...`, `bearer`, `api_key`) in source files returned no hardcoded credentials.
*   **Observation:** The application correctly implements a "Bring Your Own Key" (BYOK) architecture. Keys are stored in macOS Keychain via `KeychainService`; `UserSettings.apiKey` remains only as a legacy fallback for migration.

### 2. Sandbox & Entitlements
*   **File:** `MyTranslate/MyTranslate.entitlements`
*   **Status:** Pass
*   **Details:** The app correctly requests:
    *   `com.apple.security.app-sandbox`: `true` (Required for Mac App Store / safe distribution)
    *   `com.apple.security.network.client`: `true` (Required for API access)
*   **Observation:** No unnecessary file system or hardware permissions are requested.

### 3. Dependencies & Licensing
*   **Dependency:** `SwiftFSRS`
*   **Status:** Pass
*   **Details:** The library is used as a linked framework (evident in `project.pbxproj`).
*   **Requirement:** The project `README.md` already acknowledges this dependency. Ensure the `SwiftFSRS` license permits this usage (typically MIT/Apache 2.0, which is standard for Swift packages).

## ℹ️ Minor Recommendations

### 1. Default Model Configuration
*   **File:** `MyTranslate/Utilities/Constants.swift`
*   **Item:** Defaults for endpoint/model
*   **Note:** Keep defaults public-friendly: `Constants.AI.defaultEndpoint` is empty and provider-specific defaults live in `AIProvider` (e.g. OpenAI uses `gpt-4o`, Anthropic uses `claude-opus-4-6`).
*   **Recommendation:** If you change defaults in the future, avoid deployment-specific values and document any provider caveats in `README.md`.

### 2. Logging
*   **File:** `MyTranslate/Services/DebugLogService.swift`
*   **Note:** Ensure `DebugLogService` does not log full request bodies or API keys in Release builds. (Current implementation appears to log prompt text, which is generally acceptable for a local client, but verify `debug.log` behavior in Release configuration).
