# macOS 27 modernization

The `codeedit/macos27-modernization` branch continues the recovered Swift 6 migration from the original modernization worktree. The project uses macOS 27 as its deployment target across configurations and Swift 6 across targets.

## Current progress

- Recovered the existing concurrency and SDK compatibility changes without modifying the source worktree.
- Removed legacy fallbacks in the shared glass view, utility pane toolbar and status bar. The glass representable now uses a concrete `NSGlassEffectView` type.
- Created the personal fork at https://github.com/phroggingphrog/CodeEdit.

## Verification on the Mac mini

- Swift 6.4.2 frontend parsing passed for all changed Swift sources.
- `plutil -lint CodeEdit.xcodeproj/project.pbxproj` passed.
- `git diff --check` passed.
- Full build, unit tests and rendered UI inspection are pending: this machine currently has Command Line Tools, but no full Xcode installation. Parsing does not type-check SwiftUI/AppKit code or validate concurrency isolation.

## Remaining work

1. Build with Xcode 27 and resolve remaining diagnostics; review recovered `nonisolated(unsafe)` and `@unchecked Sendable` uses.
2. Finish removing obsolete availability branches and deprecated APIs throughout the app.
3. Complete the window, navigator, editor, inspector, settings and welcome UI modernization.
4. Run unit tests and inspect the changed screens in light/dark appearances and narrow/default window sizes.

Build with signing disabled for local verification:

```sh
xcodebuild -project CodeEdit.xcodeproj -scheme CodeEdit -configuration Debug -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build
```
