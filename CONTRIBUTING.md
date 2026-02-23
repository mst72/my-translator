# Contributing

## Workflow

1. Create a feature branch from `main`:
   ```bash
   git checkout -b feature/short-description
   ```
2. Make focused changes with clear commit messages.
3. Open a pull request with problem statement, solution, and test notes.

Direct commits to `main` are blocked by `.githooks/pre-commit`.

## Local Setup

Requirements:
- macOS 15+
- Xcode 16+

Build:
```bash
xcodebuild -project MyTranslate.xcodeproj -scheme MyTranslate -configuration Debug build
```

Validation:
```bash
make test-regression
make smoke
make release-check
```

## Coding Guidelines

- Keep changes small and scoped to the issue.
- Follow existing SwiftUI + MVVM patterns in the project.
- Do not commit secrets, API keys, or local environment files.
- Prefer provider-agnostic defaults in public docs and code.

## Versioning

- Version policy is documented in `VERSIONING.md`.
- You can bump locally with `./scripts/bump_version.sh [patch|minor|major]`.
- Merges to `main` auto-bump patch/build via GitHub Actions.

## Security

If you find a vulnerability, follow `SECURITY.md` instead of opening a public issue.
