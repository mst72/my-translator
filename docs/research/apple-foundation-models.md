# Research: Apple Foundation Models Framework

**Date:** 2026-02-23
**Question:** Does it make sense to adopt Apple Foundation Models in MyTranslate?
**Verdict:** No — not at this time.

---

## What It Is

The Foundation Models framework (introduced at WWDC25) gives developers direct access to the on-device LLM that powers Apple Intelligence:

- ~3 billion parameters, 2-bit quantized
- Runs entirely on-device — no network, no data leaves the device
- Built into the OS — no app size increase
- Optimized for: summarization, extraction, classification, content generation, entity extraction

Apple explicitly states the model is **not designed for world knowledge or advanced reasoning**.

---

## Hard Blockers for MyTranslate

### 1. No Russian Language Support

Supported languages as of early 2026:

> English, French, German, Italian, Portuguese (Brazil), Spanish, Chinese (Simplified), Japanese, Korean

Upcoming additions: Danish, Dutch, Norwegian, Portuguese (Portugal), Swedish, Turkish, Chinese (Traditional), Vietnamese.

**Russian is not on the roadmap.** For a translation app where Russian is a primary language, this is a non-starter.

### 2. Wrong Tool for Translation

Translation requires world knowledge and sophisticated reasoning — exactly what Apple says this model is not designed for. A 3B 2-bit model cannot match the quality of GPT-4 / Gemini / Claude for translation tasks.

### 3. Device Restriction

Only works on Apple Intelligence-capable devices (M1+ Mac, A17 Pro+ iPhone) with Apple Intelligence enabled and in supported regions. This excludes a meaningful portion of potential users.

---

## What It Could Theoretically Help With

If language support weren't an issue, Foundation Models could be useful for:

- Vocabulary card tagging / classification (SRS feature)
- Entity extraction from translated text
- Search query suggestions

However, these are secondary tasks already handled by Apple NaturalLanguage framework or the existing AI backend.

---

## Comparison

| Criterion | Foundation Models | Current Approach |
|---|---|---|
| Translation quality | Weak (3B, 2-bit) | Strong (GPT-4 / Gemini) |
| Russian language | Not supported | Supported |
| Device coverage | Apple Intelligence only | All Macs with internet |
| Works offline | Yes | No |
| Privacy | Full (on-device) | Provider-dependent |

---

## Recommendation

Revisit in 1–2 years when Apple adds more languages and the model matures. At that point, Foundation Models could be a useful **offline fallback** (basic translation without an API key), but not a replacement for cloud providers.

**References:**
- [Foundation Models — Apple Developer Documentation](https://developer.apple.com/documentation/foundationmodels)
- [Meet the Foundation Models framework — WWDC25](https://developer.apple.com/videos/play/wwdc2025/286/)
- [Apple Foundation Models 2025 Updates — ML Research](https://machinelearning.apple.com/research/apple-foundation-models-2025-updates)
