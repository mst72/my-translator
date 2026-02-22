#!/usr/bin/env bash
set -euo pipefail

PROJECT="MyTranslate.xcodeproj"
SCHEME="MyTranslate"
CONFIGURATION="Release"
DERIVED_DATA_PATH="build"
INSTALL_DIR="/Applications"
OPEN_APP=true

usage() {
  cat <<'EOF'
Usage: scripts/install_release.sh [options]

Builds a Release app and installs it to /Applications by default.

Options:
  --install-dir <path>   Installation directory (default: /Applications)
  --derived-data <path>  DerivedData/build path (default: build)
  --no-open              Don't launch app after install
  -h, --help             Show this help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --install-dir)
      INSTALL_DIR="${2:-}"
      shift 2
      ;;
    --derived-data)
      DERIVED_DATA_PATH="${2:-}"
      shift 2
      ;;
    --no-open)
      OPEN_APP=false
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage
      exit 1
      ;;
  esac
done

if [[ -z "$INSTALL_DIR" || -z "$DERIVED_DATA_PATH" ]]; then
  echo "install-dir and derived-data must be non-empty." >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

echo "Building $SCHEME ($CONFIGURATION)..."
xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration "$CONFIGURATION" \
  -derivedDataPath "$DERIVED_DATA_PATH" \
  -clonedSourcePackagesDirPath "$DERIVED_DATA_PATH/SourcePackages" \
  build

SOURCE_APP="$DERIVED_DATA_PATH/Build/Products/$CONFIGURATION/$SCHEME.app"
TARGET_APP="$INSTALL_DIR/$SCHEME.app"

if [[ ! -d "$SOURCE_APP" ]]; then
  echo "Built app not found: $SOURCE_APP" >&2
  exit 1
fi

mkdir -p "$INSTALL_DIR"

if [[ -w "$INSTALL_DIR" ]]; then
  rm -rf "$TARGET_APP"
  ditto "$SOURCE_APP" "$TARGET_APP"
else
  echo "Install dir requires elevated privileges, requesting sudo..."
  sudo rm -rf "$TARGET_APP"
  sudo ditto "$SOURCE_APP" "$TARGET_APP"
fi

echo "Installed: $TARGET_APP"

if [[ "$OPEN_APP" == true ]]; then
  open -a "$TARGET_APP"
fi
