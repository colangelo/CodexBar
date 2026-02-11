# CodexBar — macOS menu bar app for AI coding tool usage
# Requires: Swift 6.2+, macOS 14.0+

# Default recipe
default: run

# Build for current architecture (debug)
build:
    swift build

# Build for release
build-release:
    swift build -c release

# Build universal binary (arm64 + x86_64)
build-universal:
    swift build -c release --arch arm64 --arch x86_64

# Compile, package as .app bundle, sign, and launch
run:
    ./Scripts/compile_and_run.sh

# Run with ad-hoc signing (no Developer ID needed)
run-adhoc:
    CODEXBAR_SIGNING=adhoc ./Scripts/compile_and_run.sh

# Run release build
run-release:
    ./Scripts/compile_and_run.sh --release

# Run universal release build
run-release-universal:
    ./Scripts/compile_and_run.sh --release-universal

# Run tests
test:
    swift test

# Package into CodexBar.app bundle (no launch)
package:
    ./Scripts/package_app.sh

# Package with ad-hoc signing
package-adhoc:
    CODEXBAR_SIGNING=adhoc ./Scripts/package_app.sh

# Clean build artifacts
clean:
    swift package clean
    rm -rf CodexBar.app

# Set up a self-signed dev certificate (one-time)
setup-signing:
    ./Scripts/setup_dev_signing.sh

# Show current version
version:
    @grep 'MARKETING_VERSION' version.env | cut -d= -f2

# Bootstrap Claude credentials from keychain to file (one-time)
bootstrap-claude:
    security find-generic-password -s "Claude Code-credentials" -w | python3 -c "\
    import sys, json, os; \
    data = json.loads(sys.stdin.read()); \
    path = os.path.expanduser('~/.claude/.credentials.json'); \
    open(path, 'w').write(json.dumps(data, indent=2)); \
    print(f'Written to {path}')"

# Enable Claude keychain access (causes recurring prompts)
enable-claude-keychain:
    defaults write com.steipete.CodexBar enableClaudeKeychainAccess -bool true

# Disable Claude keychain access (default, no prompts)
disable-claude-keychain:
    defaults delete com.steipete.CodexBar enableClaudeKeychainAccess || true
