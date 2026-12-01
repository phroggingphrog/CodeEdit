# macOS 27 modernization

The `codeedit/macos27-modernization` branch continues the recovered Swift 6 migration. All project configurations target macOS 27; all targets use Swift 6. The personal fork is https://github.com/phroggingphrog/CodeEdit.

## Verification on the Mac mini — December 1, 2026

Xcode 27.2 (27B52), Swift 6.4.2, macOS 27.2 SDK, arm64. Xcode was installed through the App Store, its license accepted, and first-launch components installed. Build and test evidence below comes from the Mini.

- Debug build passed with local ad-hoc signing.
- Configured unit suite passed: 140 passed, zero failures, two explicitly disabled task-control tests skipped.
- All 676 Swift sources passed frontend parsing. Project plist validation and `git diff --check` passed.
- UI targets compile, but UI execution remains blocked. The runner times out before executing any UI test: `Timed out while enabling automation mode.` The failure repeated from the logged-in desktop session and after a test-service restart. Full verification is therefore incomplete.
- The default test plan excludes snapshot suites and registry tests. These have not been verified.
- Compiler concurrency and deprecation warnings remain. SwiftLint reports warnings without serious violations. The pinned SwiftLint 0.59.1 plugin initially reported missing `Output` directories; creating its generated output directories in DerivedData allowed subsequent lint steps to complete. No dependency source was changed.

Local evidence directory: `/Users/acha/phrog-workspace/_runner/CodeEdit-mini-verification/`.

- `debug-final.log`: final Debug build.
- `unit-tests.log`, `unit-tests.xcresult`, `unit-tests-summary.json`: passing unit-only run.
- `full-tests.xcresult`: initial full-plan run, including passing units and failed UI-runner initialization.
- `ui-tests.xcresult`, `ui-retry.xcresult`: UI runner failures.

The temporary desktop test job was unloaded and the normal Automation Mode authentication requirement restored after verification attempts.

## Follow-up owned-fork audit — source revision 98791373

The Mini checkout was fast-forwarded to `98791373` (deterministic fixture fixes and complete language-server setup isolation). A fresh Debug `CodeEdit` scheme build on Xcode 27.2 passed with local ad-hoc signing. `codesign --verify --deep --strict` passed for the built app.

A fresh serial `-only-testing:CodeEditTests` attempt and a full `CodeEdit` scheme test attempt did not finish test execution. The serial launch stalled; the full attempt was interrupted after its 120-second timeout, with 15 seconds allowed for shutdown. CUA independently reported: “The Mac is locked and automatic unlock could not unlock it.” No desktop input or takeover was attempted, and the MacBook was not used. These interrupted runs do not establish a fresh unit or full-scheme pass for `98791373`. Earlier serial evidence remains historical evidence only.

Logs and attempted result bundles are in `/Users/acha/phrog-workspace/_runner/mac-audit-20261201/`: `codeedit-debug.log`, `codeedit-units.log`, `codeedit-full.log`, and `codeedit-full-exit.json`. The full-scheme/UI gap remains open until the Mini is unlocked and the test-runner launch can be verified. The earlier SwiftLint output-directory and UI-runner failures remain explicitly recorded above.

## Fixes made during verification

- Isolated AppKit-facing tests and language-server document operations to the main actor, fixing Swift 6 compilation errors and runtime executor assertions.
- Replaced the UI tests' mutable global temporary-name registry with UUIDs.
- Made the buffering language-server mock an actor; ensured its timeout cancels the event stream instead of hanging.
- Preserved caller isolation in the asynchronous polling helper.
- Waited for evaluated search results to publish before `search()` returns.
- Explicitly folded diacritics before fuzzy-search ASCII conversion.
- Avoided synchronously dispatching a document reload onto the main queue when already running there.
- Updated UI selectors, file-opening waits, terminal-output assertions, and About-window diagnostics. Runtime verification of these UI changes is still pending on the Mini.

## Commands

```sh
xcodebuild -project CodeEdit.xcodeproj -scheme CodeEdit -configuration Debug \
  -destination 'platform=macOS' \
  -derivedDataPath /Users/acha/phrog-workspace/_runner/CodeEdit-mini-derived \
  -skipMacroValidation -skipPackagePluginValidation -jobs 4 \
  CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= build

xcodebuild -project CodeEdit.xcodeproj -scheme CodeEdit -configuration Debug \
  -destination 'platform=macOS' \
  -derivedDataPath /Users/acha/phrog-workspace/_runner/CodeEdit-mini-derived \
  -only-testing:CodeEditTests -parallel-testing-enabled NO \
  -skipMacroValidation -skipPackagePluginValidation \
  CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= test-without-building
```

## Remaining work

Resolve the Mini's UI automation initialization failure and run the UI suite. Review remaining unsafe concurrency escape hatches, finish deprecated API and availability-guard cleanup, and complete the planned UI redesign with light/dark and narrow/default window inspection.
