#!/bin/bash
set -euo pipefail

# Build MoleDesk as a self-contained, ad-hoc signed macOS application bundle.
# Requirements: macOS 13+, Command Line Tools (Swift 5.7+), Mole installed by
# Homebrew (the build machine's Mole 1.78.0 is bundled as a fallback engine).

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="$ROOT/build"
RELEASE="$ROOT/Release"
APP="$RELEASE/MoleDesk.app"
ARCH="${ARCH:-$(uname -m)}"
VERSION="1.1.0"

SWIFTC="$(xcrun --find swiftc)"
CLANG_MODULE_CACHE_PATH="$BUILD/ClangModuleCache"
export CLANG_MODULE_CACHE_PATH
mkdir -p "$BUILD/ModuleCache" "$BUILD/ClangModuleCache"

# On this Mac the default SDK was refreshed slightly after the compiler.
# Swift refuses an SDK newer than its frontend, so select the newest installed
# SDK whose compiler revision is not newer than swiftc. Override with
# MOLEDESK_SDK=/path/to/MacOSX.sdk if needed.
if [[ -n "${MOLEDESK_SDK:-}" ]]; then
    SDK="$MOLEDESK_SDK"
else
    SDK="$("$SWIFTC" --version 2>&1 | /usr/bin/python3 -c '
import glob, os, re, subprocess, sys

text = sys.stdin.read()
match = re.search(r"swiftlang-([0-9.]+)", text)
if not match:
    sys.exit(0)
compiler = tuple(int(x) for x in match.group(1).split(".") if x.isdigit())

def version_tuple(value):
    return tuple(int(x) for x in value.split(".") if x.isdigit())

candidates = []
for path in glob.glob("/Library/Developer/CommandLineTools/SDKs/MacOSX*.sdk"):
    interface = os.path.join(path, "usr/lib/swift/Swift.swiftmodule/arm64e-apple-macos.swiftinterface")
    if not os.path.isfile(interface):
        continue
    try:
        with open(interface, encoding="utf-8") as handle:
            header = handle.read(512)
    except OSError:
        continue
    found = re.search(r"swiftlang-([0-9.]+)", header)
    if not found:
        continue
    version = version_tuple(found.group(1))
    if version <= compiler:
        candidates.append((version, path))
if candidates:
    print(max(candidates)[1])
')"
    if [[ -z "$SDK" ]]; then
        SDK="$(xcrun --show-sdk-path)"
    fi
fi

echo "Building MoleDesk $VERSION ($ARCH) with SDK: $SDK"

TARGET="$ARCH-apple-macos13.0"
mkdir -p "$BUILD"
"$SWIFTC" \
    -O -swift-version 5 \
    -target "$TARGET" \
    -sdk "$SDK" \
    -module-cache-path "$BUILD/ModuleCache" \
    -parse-as-library \
    -framework SwiftUI -framework AppKit -framework UniformTypeIdentifiers \
    -o "$BUILD/MoleDesk" \
    "$ROOT"/Sources/*.swift

# Regenerate the icon from source so the bundle matches the checked-in artwork.
"$SWIFTC" \
    -O -swift-version 5 \
    -target "$TARGET" \
    -sdk "$SDK" \
    -module-cache-path "$BUILD/ModuleCache" \
    -framework AppKit \
    -o "$BUILD/make_icon" \
    "$ROOT/Scripts/make_icon.swift"
rm -rf "$BUILD/AppIcon.iconset"
"$BUILD/make_icon" "$BUILD/AppIcon.iconset" >/dev/null
mkdir -p "$ROOT/Resources"
iconutil -c icns "$BUILD/AppIcon.iconset" -o "$ROOT/Resources/AppIcon.icns"
cp "$BUILD/AppIcon.iconset/icon_512x512@2x.png" "$ROOT/Resources/AppIcon-1024.png"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BUILD/MoleDesk" "$APP/Contents/MacOS/MoleDesk"
chmod 755 "$APP/Contents/MacOS/MoleDesk"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
printf 'APPL????' > "$APP/Contents/PkgInfo"

# Bundle the exact Mole 1.78.0 installation from this Mac so the app keeps
# working if the Homebrew link is later removed. At runtime the installed
# /opt/homebrew/bin/mole (or another detected install) is preferred.
MOLE_BIN="${MOLE_ENGINE_BIN:-$(command -v mole || true)}"
if [[ -z "$MOLE_BIN" || ! -x "$MOLE_BIN" ]]; then
    echo "error: Mole CLI not found. Install it first with: brew install mole" >&2
    exit 1
fi
MOLE_REAL="$(/usr/bin/python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$MOLE_BIN")"
MOLE_CELLAR="$(cd "$(dirname "$MOLE_REAL")/.." && pwd)"
if [[ ! -x "$MOLE_REAL" || ! -d "$MOLE_CELLAR/libexec/lib" ]]; then
    echo "error: could not locate the complete Mole Cellar at $MOLE_CELLAR" >&2
    exit 1
fi
echo "Bundling Mole engine from: $MOLE_CELLAR"
ditto "$MOLE_CELLAR" "$APP/Contents/Resources/Engine"
chmod 755 "$APP/Contents/Resources/Engine/libexec/mole"
[[ -x "$APP/Contents/Resources/Engine/libexec/bin/status-go" ]] && chmod 755 "$APP/Contents/Resources/Engine/libexec/bin/status-go"
[[ -x "$APP/Contents/Resources/Engine/libexec/bin/analyze-go" ]] && chmod 755 "$APP/Contents/Resources/Engine/libexec/bin/analyze-go"

# License and attribution travel with the app and source distribution.
cp "$ROOT/LICENSE" "$APP/Contents/Resources/LICENSE"
cp "$ROOT/THIRD_PARTY_NOTICES.md" "$APP/Contents/Resources/THIRD_PARTY_NOTICES.md"
cp "$ROOT/Resources/AppIcon-1024.png" "$APP/Contents/Resources/AppIcon-1024.png"

# Ad-hoc signing is enough for a locally built, double-clickable app. It is
# intentionally not Developer ID signed or notarized; see README for details.
codesign --force --deep --sign - --timestamp=none "$APP" >/dev/null
codesign --verify --deep --strict --verbose=2 "$APP"

ZIP="$RELEASE/MoleDesk-$VERSION-macOS-$ARCH.zip"
rm -f "$ZIP"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"
echo
echo "Built: $APP"
echo "Zip:   $ZIP"
echo "Size:  $(du -sh "$APP" | awk '{print $1}')"
