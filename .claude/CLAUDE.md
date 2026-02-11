- remember to git commit with sufficient granularity at the end of each Phase
- always use main for the main git branch and not master
- use always use uv for python packaging and venv, use the uv add syntax and avoid using the uv pip commands if possible, use uv native counterparts
- for small scripts that are just one file use PEP 723 compatible header with uv (#!/usr/bin/env uv -S)
- always use `command gh` instead of `gh` when calling the GitHub CLI
- claude-mem: we run a local fix branch (`fix/import-chroma-backfill`, PR #1064) that adds Chroma sync for imported observations. When upstream claude-mem releases a new version, run `~/.claude-mem/rebase-fix.sh` to rebase our fix onto the new version. Once the PR is merged upstream, switch back to main and delete the script.

## Project: CodexBar

macOS menu bar app (Swift 6.2, SwiftUI/AppKit) showing AI coding tool usage (Claude, Copilot, Gemini, etc.) via provider-specific APIs and keychain-stored credentials.

### Build & Run

- `just run` — compile, package .app bundle, sign, launch (uses `Scripts/compile_and_run.sh`)
- `just run-adhoc` — same but with ad-hoc signing (no Developer ID)
- `just build` — swift build only (no .app bundle)
- `just test` — run test suite
- `just clean` — remove build artifacts

### Architecture

- **CodexBar** — main menu bar app executable (LSUIElement, no Dock icon)
- **CodexBarCore** — shared library: providers, data models, keychain logic
- **CodexBarCLI** — CLI companion (also works on Linux)
- **CodexBarWidget** — WidgetKit extension
- **CodexBarClaudeWatchdog** — helper to manage orphaned Claude processes
- Bundle ID: `com.steipete.codexbar` (debug: `.debug`)
- App Group: `group.com.steipete.codexbar`

### Key Files

- `Package.swift` — SPM package definition, all targets and dependencies
- `Sources/CodexBar/CodexbarApp.swift` — app entry point, AppDelegate
- `Sources/CodexBarCore/Providers/Claude/ClaudeOAuth/ClaudeOAuthCredentials.swift` — Claude OAuth credential management, keychain access gating
- `Sources/CodexBarCore/KeychainCacheStore.swift` — CodexBar's own credential cache
- `Sources/CodexBarCore/KeychainAccessGate.swift` — global keychain disable switch
- `Scripts/compile_and_run.sh` — dev build loop (compile, package, sign, launch)
- `Scripts/package_app.sh` — creates .app bundle with Info.plist, entitlements, embedded frameworks
- `version.env` — marketing version and build number

### Claude Keychain Access

Claude Code keychain access is **disabled by default** in this fork to prevent recurring macOS password prompts (upstream #108, #197, #243, #340). The `keychainAccessAllowed` property in `ClaudeOAuthCredentials.swift` requires explicit opt-in.

- `just bootstrap-claude` — one-time extraction of credentials from keychain to `~/.claude/.credentials.json`
- `just enable-claude-keychain` — re-enable direct keychain access (will cause prompts)
- `just disable-claude-keychain` — disable keychain access (default)

CodexBar reads credentials from file, caches in its own keychain (`com.steipete.codexbar.cache`), and delegates token refresh to the Claude CLI binary.

### Environment Variables

- `CODEXBAR_SIGNING=adhoc` — ad-hoc signing (no Developer ID needed)
- `APP_IDENTITY` — custom codesigning identity
- `CODEXBAR_USE_LOCAL_SWEETCOOKIEKIT=1` — use local SweetCookieKit checkout
- `CODEXBAR_LOG_LEVEL` — debug log level
- `CODEXBAR_FORCE_CLEAN` — force clean build
