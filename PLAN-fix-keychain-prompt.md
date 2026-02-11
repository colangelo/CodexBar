# Fix: Stop Claude Code keychain prompt from recurring

## Context

CodexBar reads Claude OAuth credentials from the `Claude Code-credentials` macOS keychain item owned by Claude CLI. The "Always Allow" authorization doesn't stick because **Claude Code periodically refreshes its OAuth tokens, which resets the keychain ACL** — stripping CodexBar's access. This is a well-known issue (upstream #108, #197, #243, #340) affecting many users, with some uninstalling the app over it.

The user has no `~/.claude/.credentials.json` file, so CodexBar always falls through to the keychain. Even "silent" non-interactive keychain probes (`LAContext.interactionNotAllowed`) can trigger the legacy keychain prompt on some macOS configurations.

## Approach

**Introduce a dedicated `enableClaudeKeychainAccess` UserDefaults toggle** (opt-in, default off) that prevents ALL access to the `Claude Code-credentials` keychain service, while still allowing CodexBar's own keychain cache (`com.steipete.codexbar.cache`) and the credentials file to work normally.

Then **bootstrap credentials** by extracting them from the keychain once via the `security` CLI (which uses Terminal's code signature — "Always Allow" sticks for Apple-signed apps) and writing `~/.claude/.credentials.json`.

### Why this works end-to-end

1. Bootstrap: `security find-generic-password` extracts credentials to `~/.claude/.credentials.json` (one-time)
2. CodexBar reads from file -> caches in its own keychain -> serves from cache
3. When tokens expire: CodexBar delegates refresh to the `claude` CLI binary (runs as a subprocess, not keychain access)
4. Claude CLI refreshes tokens, updates the file -> CodexBar detects file change, re-reads
5. No keychain prompt ever again

## Changes

### 1. Disable Claude CLI keychain access by default

**File:** `Sources/CodexBarCore/Providers/Claude/ClaudeOAuth/ClaudeOAuthCredentials.swift` (line 1433)

Modify the `keychainAccessAllowed` computed property to be opt-in:

```swift
private static var keychainAccessAllowed: Bool {
    #if DEBUG
    if let override = self.keychainAccessOverride {
        return !override
    }
    #endif
    // Opt-in: only allow Claude keychain access when explicitly enabled.
    // Prevents recurring macOS keychain prompts caused by Claude Code ACL resets.
    guard UserDefaults.standard.object(forKey: "enableClaudeKeychainAccess") as? Bool == true else {
        return false
    }
    return !KeychainAccessGate.isDisabled
}
```

This single property gates ALL Claude CLI keychain access paths:
- Interactive reads (`loadFromClaudeKeychain`)
- Non-interactive reads (`loadFromClaudeKeychainNonInteractive`)
- Discovery queries (`claudeKeychainCandidatesWithoutPrompt`)
- Freshness sync (`syncFromClaudeKeychainWithoutPrompt`)
- Fingerprinting (`currentClaudeKeychainFingerprintWithoutPrompt`)
- Repair path (`repairFromClaudeKeychainWithoutPromptIfAllowed`)

No app initialization changes needed — `object(forKey:)` returns `nil` when the key isn't set, giving us "disabled by default" semantics.

### 2. Bootstrap credentials from keychain via CLI

One-time manual step (no code change needed):

```bash
security find-generic-password -s "Claude Code-credentials" -w | python3 -c "
import sys, json, os
data = json.loads(sys.stdin.read())
path = os.path.expanduser('~/.claude/.credentials.json')
with open(path, 'w') as f:
    json.dump(data, f, indent=2)
print(f'Written to {path}')
"
```

This reads the keychain item via Terminal (whose "Always Allow" persists), writes the file that CodexBar already knows how to read.

## Files to modify

1. `Sources/CodexBarCore/Providers/Claude/ClaudeOAuth/ClaudeOAuthCredentials.swift` — modify `keychainAccessAllowed` (line 1433)

## Verification

1. Build and run CodexBar — no keychain prompt should appear
2. If `~/.claude/.credentials.json` exists: Claude usage should load via file -> cache path
3. If file doesn't exist: Claude provider shows "not found" (expected — run bootstrap)
4. After bootstrap: Claude usage loads, tokens auto-refresh via Claude CLI delegation
5. Wait for token expiry cycle — no keychain prompt, credentials refresh via file path

## Re-enable path (if ever needed)

```bash
defaults write com.steipete.CodexBar enableClaudeKeychainAccess -bool true
```
