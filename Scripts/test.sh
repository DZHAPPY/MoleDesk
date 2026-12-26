#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="$ROOT/build"
SWIFTC="$(xcrun --find swiftc)"

# Select an SDK no newer than the installed Swift frontend. See build_app.sh.
SDK="$("$SWIFTC" --version 2>&1 | /usr/bin/python3 -c '
import glob, os, re, sys
text = sys.stdin.read()
match = re.search(r"swiftlang-([0-9.]+)", text)
if not match: sys.exit(0)
compiler = tuple(int(x) for x in match.group(1).split(".") if x.isdigit())
def version_tuple(value):
    return tuple(int(x) for x in value.split(".") if x.isdigit())
candidates = []
for path in glob.glob("/Library/Developer/CommandLineTools/SDKs/MacOSX*.sdk"):
    interface = os.path.join(path, "usr/lib/swift/Swift.swiftmodule/arm64e-apple-macos.swiftinterface")
    if not os.path.isfile(interface): continue
    try:
        with open(interface, encoding="utf-8") as handle:
            header = handle.read(512)
    except OSError:
        continue
    found = re.search(r"swiftlang-([0-9.]+)", header)
    if not found: continue
    version = version_tuple(found.group(1))
    if version <= compiler: candidates.append((version, path))
if candidates: print(max(candidates)[1])
')"
if [[ -z "${SDK:-}" ]]; then SDK="$(xcrun --show-sdk-path)"; fi

CLANG_MODULE_CACHE_PATH="$BUILD/ClangModuleCache"
export CLANG_MODULE_CACHE_PATH
mkdir -p "$BUILD/ModuleCache" "$BUILD/tests" "$BUILD/snapshots"
cp -R "$ROOT/Tests/Fixtures" "$BUILD/tests/"

COMMON_FLAGS=(
    -swift-version 5
    -target "$(uname -m)-apple-macos13.0"
    -sdk "$SDK"
    -module-cache-path "$BUILD/ModuleCache"
    -framework SwiftUI -framework AppKit -framework UniformTypeIdentifiers
)
SOURCES=()
for file in "$ROOT"/Sources/*.swift; do
    [[ "$file" == */MoleDeskApp.swift ]] || SOURCES+=("$file")
done

"$SWIFTC" -O "${COMMON_FLAGS[@]}" -o "$BUILD/tests/MoleDeskParserTests" \
    "${SOURCES[@]}" "$ROOT/Tests/main.swift"
(cd "$BUILD/tests" && ./MoleDeskParserTests)

chmod +x "$ROOT/Tests/fake_mole.sh"
"$SWIFTC" -O "${COMMON_FLAGS[@]}" -parse-as-library -o "$BUILD/tests/MoleDeskModelTests" \
    "${SOURCES[@]}" "$ROOT/Tests/ModelMain.swift"
(
    cd "$BUILD/tests"
    MOLEDESK_MOLE_PATH="$ROOT/Tests/fake_mole.sh" \
    MOLEDESK_FAKE_FIXTURES="$ROOT/Tests/Fixtures" \
    ./MoleDeskModelTests "$ROOT/Tests/fake_mole.sh" "$ROOT/Tests/Fixtures"
)

if [[ "${1:-}" == "--snapshots" ]]; then
    cp "$ROOT/Resources/AppIcon.icns" "$BUILD/tests/AppIcon.icns"
    "$SWIFTC" -O "${COMMON_FLAGS[@]}" -parse-as-library -o "$BUILD/tests/MoleDeskSnapshots" \
        "${SOURCES[@]}" "$ROOT/Tests/SnapshotMain.swift"
    rm -f "$BUILD"/snapshots/*.png
    "$BUILD/tests/MoleDeskSnapshots" "$ROOT/Tests/Fixtures" "$BUILD/snapshots"
fi
