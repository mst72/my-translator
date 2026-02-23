# Versioning Policy

This project uses Semantic Versioning for `MARKETING_VERSION`:
- `MAJOR` for breaking changes
- `MINOR` for backward-compatible features
- `PATCH` for fixes and small improvements

`CURRENT_PROJECT_VERSION` is the build number and increments alongside version bumps.

## Automation

- After each merge to `main`, GitHub Actions auto-increments:
  - `MARKETING_VERSION` patch (`x.y.z` -> `x.y.(z+1)`)
  - `CURRENT_PROJECT_VERSION` (`n` -> `n+1`)
- The action commits back to `main` as `github-actions[bot]`.

## Manual Bump

Use:
```bash
./scripts/bump_version.sh patch
./scripts/bump_version.sh minor
./scripts/bump_version.sh major
```
