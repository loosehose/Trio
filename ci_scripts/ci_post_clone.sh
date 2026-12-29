#!/bin/sh
set -euo pipefail

# Xcode Cloud post-clone hook for Trio.
# Configures DEVELOPER_TEAM and APP_BUILD_NUMBER via ConfigOverride.xcconfig
# and ensures all git submodules are initialized before Xcode resolves packages.

REPO_ROOT="${CI_PRIMARY_REPOSITORY_PATH:-$(cd "$(dirname "$0")/.." && pwd)}"
cd "$REPO_ROOT"

TEAM="${DEVELOPER_TEAM:-KTC4W5PA47}"
BUILD_NUM="${CI_BUILD_NUMBER:-1}"

cat > "$REPO_ROOT/ConfigOverride.xcconfig" <<EOF
DEVELOPER_TEAM = ${TEAM}
APP_BUILD_NUMBER = ${BUILD_NUM}
EOF

echo "Wrote ConfigOverride.xcconfig (DEVELOPER_TEAM=${TEAM}, APP_BUILD_NUMBER=${BUILD_NUM})"

# Ensure all submodules (LoopKit, TandemKit, OmnipodKit, etc.) are present
git submodule sync --recursive
git submodule update --init --recursive

# Allow Swift Package plugins/macros without interactive Xcode prompts
defaults write com.apple.dt.Xcode IDESkipPackagePluginFingerprintValidatation -bool YES
defaults write com.apple.dt.Xcode IDESkipMacroFingerprintValidation -bool YES
