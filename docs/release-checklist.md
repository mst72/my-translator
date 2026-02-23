# Release Checklist

## 1. Build and Offline Regression

Run:

```bash
make build
make test-regression
```

Expected:
- Build succeeds.
- All offline regression tests pass.

## 2. Provider Smoke Checks

Run:

```bash
make smoke
```

Notes:
- Providers without credentials are marked `SKIP`.
- Any `FAIL` exits non-zero.
- Recommended env vars:
  - `OPENAI_API_KEY`, `OPENAI_MODEL`, `OPENAI_ENDPOINT`
  - `GEMINI_API_KEY`, `GEMINI_MODEL`, `GEMINI_ENDPOINT`
  - `ANTHROPIC_API_KEY`, `ANTHROPIC_MODEL`, `ANTHROPIC_ENDPOINT`
  - `DIAL_API_KEY`, `DIAL_MODEL`, `DIAL_ENDPOINT`, `DIAL_API_VERSION`
  - `OLLAMA_ENDPOINT`, `OLLAMA_MODEL`

## 3. Manual Translator Sanity Checks

- Translate a short sentence (`<= 10` words).
- Translate a longer sentence (`>= 20` words).
- Verify tabs:
  - `Interlinear` is not empty.
  - `Morphology` is not empty.
  - `Grammar` renders without errors.
- Verify no persistent red decode errors in Debug Log.

## 4. Pre-merge Hygiene

- Confirm `git status` is clean or expected.
- Document behavior changes in PR notes.
- Include smoke results and regression test output in PR test notes.
