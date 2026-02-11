# Fix: Uniform menu bar icon across all providers

## Context

The CodexBar menu bar icon renders provider-specific decorations on the usage bars — Claude gets blocky notch arms/legs, Codex gets a face with eyes and hat, Gemini gets 4-pointed sparkle stars, Warp gets tilted fox eyes, etc. This causes the icon to visually shift in size and shape when switching between provider tabs, which is jarring. The only meaningful difference between providers should be the fill level of the two bars.

## Approach

Remove all provider-specific decoration parameters from `drawBar()` calls so every provider renders identical capsule-shaped bars. Keep the decoration code in place (dead code for now) to minimize diff and allow easy revert.

## File to modify

`Sources/CodexBar/IconRenderer.swift`

### Change 1: Force capsule corner radius (line 152)

The corner radius currently varies: Claude=0 (sharp), Warp=3, others=capsule. Make it always capsule:

```swift
// Before:
let cornerRadiusPx = addNotches ? 0 : (addWarpTwist ? 3 : rectPx.h / 2)

// After:
let cornerRadiusPx = rectPx.h / 2
```

### Change 2: Remove all decoration flags from drawBar() calls (lines 658-750)

There are 6 `drawBar()` call sites that pass style-conditional decoration flags. Strip all decoration params from each, leaving only `rectPx`, `remaining`, `alpha`, and `blink` where needed.

Call sites at lines: 660, 675, 681, 696, 709, 725, 738

Example (line 660-669):
```swift
// Before:
drawBar(
    rectPx: topRectPx,
    remaining: topValue,
    addNotches: style == .claude,
    addFace: style == .codex,
    addGeminiTwist: style == .gemini || style == .antigravity,
    addAntigravityTwist: style == .antigravity,
    addFactoryTwist: style == .factory,
    addWarpTwist: style == .warp,
    blink: blink)

// After:
drawBar(
    rectPx: topRectPx,
    remaining: topValue)
```

### Change 3: Remove Warp special-case layout (lines 671-690)

The Warp-specific branch (`if style == .warp`) under `!hasWeekly || warpNoBonus` renders a different bar layout. Remove the Warp special case so it falls through to the same layout as other providers.

Also remove the `warpNoBonus` variable (line 656) and the `style == .warp` condition at line 672.

## Verification

1. `just run` — build and launch
2. Switch between Codex, Claude, and Gemini tabs — menu bar icon should look identical (same capsule shape, same size) with only fill levels differing
3. Verify the icon still animates (blink still passed through on some paths, but decorations won't render)
