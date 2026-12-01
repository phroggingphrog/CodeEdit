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

## Mac mini follow-up on fork `main`

The Mini runs macOS 27.0 (26A425) with Xcode 27.2 (27B52) and the macOS 27.2 SDK. The navigator smoke test passed from the unlocked Aqua session using the test configuration produced by `build-for-testing`. The system log records `Finished enabling Automation Mode` before the first test and `Finished disabling Automation Mode` after it. The Mini's normal authentication policy was active for both runs. The earlier timeouts stopped at the Automation Mode request. The reason the earlier system service stopped answering remains undetermined.

The baseline run at `542480f0` reported 155 passed, four failed and two skipped. UI failures included creating a file in the test runner's private container without a write grant, hiding every interface panel, and closing a workspace with Command-W. The follow-up opens the write fixture through the macOS Open dialog and checks the new files on disk as well as in the navigator and tab bar. It also scopes editor highlighting state to the open document and targets the current workspace for Close Tab and Toggle Utility Area.

The follow-up Debug build and strict signature verification passed. The full run ended with `TEST EXECUTE SUCCEEDED`: 140 unit tests and all 19 UI tests passed, with zero failures and two disabled task tests skipped. XCTest reported three SwiftUI warnings about publishing changes during view updates. This run did not emit the earlier Tree-sitter state warning. Results and build logs are in `/Users/acha/phrog-workspace/_runner/CodeEdit-macos27.XXXXXXXX.noindex/`.

Use the generated `.xctestrun` path to run the tests separately from the build:

```sh
xcodebuild -xctestrun /path/to/CodeEdit_CodeEditTestPlan_macosx27.2-arm64.xctestrun \
  -destination 'platform=macOS,arch=arm64' -parallel-testing-enabled NO \
  -resultBundlePath /path/to/CodeEdit.xcresult test-without-building
```

On a fresh build directory, SwiftLint 0.59.1 can finish linting and still report `The folder “Output” doesn’t exist.` If this occurs, create `Output` in each generated `SwiftLint` directory under `DerivedData/Build/Intermediates.noindex/BuildToolPluginIntermediates` and rerun `build-for-testing`. The workaround affects only the generated build directory.

## SwiftPM dependency refresh — phase 2

Resolved on the Mini with Xcode 27.2 (27B52) / macOS 27.2 SDK / Swift 6.4.2, deployment target macOS 27. Every pin now sits at the newest release its constraints allow.

```sh
xcodebuild -project CodeEdit.xcodeproj -scheme CodeEdit -destination 'platform=macOS' \
  -derivedDataPath <scratch> -clonedSourcePackagesDirPath <scratch>/SourcePackages \
  -skipMacroValidation -skipPackagePluginValidation -resolvePackageDependencies
```

The package refresh started with 34 pins. SnapshotTesting 1.19.7 added Swift Custom Dump and Swift Issue Reporting. The native Settings changes replaced both SwiftUI Introspect call sites, so the final graph has 35 pins. SnapshotTesting now allows SwiftSyntax 604.0.0, and its assertions use `assertSnapshot(of:)`. Xcode 27.2 resolved the updated graph and built both test targets with the new snapshot packages.

Upgraded: CodeEditSourceEditor 0.15.2, GRDB 7.12.1 (major), Sparkle 2.10.1, SwiftUI-Introspect 27.2.0 (major, renumbered to macOS releases), SwiftLintPlugin 0.65.0, swift-async-algorithms 1.1.7, swift-collections 1.7.7, LanguageServerProtocol 0.14.2, ZIPFoundation 0.9.21, plus the transitive patches JSONRPC 0.9.2, Queue 0.2.2, Rearrange 2.1.1, ProcessEnv 1.0.1, TextStory 0.9.2 and tree-sitter 0.25.10.

Held, with the blocking constraint:

- **CodeEditLanguages 0.1.20** — `CodeEditSourceEditor` 0.15.2 requires it `exact`; 0.1.21 needs a new source-editor release.
- **tree-sitter 0.25.10** — `SwiftTreeSitter` 0.25.0 requires `.upToNextMinor(0.25.0)`, so 0.26/0.27 are unreachable until SwiftTreeSitter releases.
- **swift-glob 0.2.0** — `LanguageClient` 0.8.2 requires `from: 0.0.0` (`< 1.0.0`); 1.0.0 is blocked upstream.
- **SwiftTerm** — pinned to the `codeedit` fork branch (`2f36f54`); the fork publishes no tags and the branch head still matches the pin.

Call-site migrations: `SoftwareUpdater` now supplies the appcast URL through `SPUUpdaterDelegate.feedURLString(for:)` and clears the feed URL the deprecated `setFeedURL` persisted. Menu and Settings share one main-actor updater controller. The two Settings call sites now use native SwiftUI APIs instead of SwiftUI Introspect.

`The folder “Output” doesn’t exist.` is not fixed by SwiftLintPlugin 0.65.0 — `Plugins/SwiftLint/main.swift` is byte-identical to 0.59.1 and still passes `outputFilesDirectory` without creating it. The diagnostic is non-fatal (`TEST BUILD SUCCEEDED`). For a clean log either pre-create `Output` in each `BuildToolPluginIntermediates/*/SwiftLint` directory, or set `DISABLE_SWIFTLINT=1` for local builds (the plugin then returns no commands) and keep `swiftlint --strict` in `.github/workflows/lint.yml` as the enforcing pass. A real fix belongs upstream in the plugin; package checkouts are never edited.

## Integrated macOS 27 build

The integrated revision `5d4c50ec` built Debug and Release with Xcode 27.2 and Swift 6.4.2 on the Mac mini running macOS 27.0. Both bundles passed strict ad-hoc signature verification. SwiftLint 0.65.0 reported zero findings in strict mode. The configured unit suite passed 161 tests and skipped two disabled task tests. The UI runner stopped at Automation Mode authentication before any UI test executed. The Mini still requires authentication. Build logs and `.xcresult` bundles are in `/Users/acha/phrog-workspace/_runner/CodeEdit-upgrade.CJDQzr/`.

In the sandboxed app, a local Git fixture showed its active branch, modified file, commit history, and local branches. The unit tests also exercised Git status and diff. The narrow workspace showed all three Source Control segments at the 242-point navigator width. Visual evidence remains local. See [workspace changes](macos27-phase4-workspace-chrome.md) for the native API changes.

The separately enabled legacy component snapshots matched two of ten references before the native workspace changes. The run preserved the old images. Branch switching and notification actions from toolbar overflow, full UI automation, the MacBook, macOS 27.2.1, and a signed Sparkle update remain unverified.
