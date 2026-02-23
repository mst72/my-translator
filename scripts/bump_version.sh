#!/usr/bin/env bash
set -euo pipefail

LEVEL="${1:-patch}"
PBXPROJ="MyTranslate.xcodeproj/project.pbxproj"
CLAUDE_FILE="CLAUDE.md"

if [[ ! -f "$PBXPROJ" ]]; then
  echo "File not found: $PBXPROJ" >&2
  exit 1
fi

if [[ "$LEVEL" != "patch" && "$LEVEL" != "minor" && "$LEVEL" != "major" ]]; then
  echo "Usage: $0 [patch|minor|major]" >&2
  exit 1
fi

current_version="$(grep -m1 'MARKETING_VERSION = ' "$PBXPROJ" | sed -E 's/.*MARKETING_VERSION = ([0-9]+\.[0-9]+\.[0-9]+);/\1/')"
current_build="$(grep -m1 'CURRENT_PROJECT_VERSION = ' "$PBXPROJ" | sed -E 's/.*CURRENT_PROJECT_VERSION = ([0-9]+);/\1/')"

IFS='.' read -r major minor patch <<< "$current_version"

case "$LEVEL" in
  patch)
    patch=$((patch + 1))
    ;;
  minor)
    minor=$((minor + 1))
    patch=0
    ;;
  major)
    major=$((major + 1))
    minor=0
    patch=0
    ;;
esac

new_version="${major}.${minor}.${patch}"
new_build=$((current_build + 1))

perl -0pi -e "s/MARKETING_VERSION = \\Q${current_version}\\E;/MARKETING_VERSION = ${new_version};/g; s/CURRENT_PROJECT_VERSION = ${current_build};/CURRENT_PROJECT_VERSION = ${new_build};/g" "$PBXPROJ"

if [[ -f "$CLAUDE_FILE" ]]; then
  perl -0pi -e "s/Current: \`[0-9]+\\.[0-9]+\\.[0-9]+\`/Current: \`${new_version}\`/g" "$CLAUDE_FILE"
fi

echo "Version: ${current_version} -> ${new_version}"
echo "Build: ${current_build} -> ${new_build}"
