# Phase 4 — native workspace chrome adoption

Base revision: `aad3511051b84a95fb8e70aa4ba480b11b23640b`
Branch: `codeedit/macos27-usability`
Target/SDK: macOS 27.0 deployment target, Swift 6, Xcode 27.2 (`MacOSX27.2.sdk`)

Every surface below was reviewed against the installed macOS 27.2 SDK. Because the deployment target is
macOS 27.0 and the language mode is Swift 6, each `#available(macOS 26)` / `#unavailable(macOS 26)` guard
in these files was already dead code: the 26 branch always ran, the fallback never compiled into the
binary. Those guards were collapsed rather than "upgraded", which is most of the line-count reduction.

## Per-surface adoption

### Window toolbar — `CodeEditWindowController+Toolbar.swift`
| Change | API evidence |
| --- | --- |
| Stable toolbar identifier (`CodeEditWorkspaceToolbar`) instead of a fresh `UUID` per rebuild | `NSToolbar(identifier:)` |
| Dropped `showsBaselineSeparator`; deprecated in macOS 15 with "No longer supported" | `NSToolbar.showsBaselineSeparator` (deprecated) |
| Collapsed the dead pre-26 layout (`unifiedCompact`, `labelOnly`, separate start/stop task items) | — |
| Every item now sets `label` + `paletteLabel`, so clipped items name themselves in the overflow menu and to VoiceOver | `NSToolbarItem.label`, `.paletteLabel` |
| Branch and Notifications use explicit overflow menu actions | `NSToolbarItem.menuFormRepresentation` |
| `toolbarImmovableItemIdentifiers` pins both sidebar toggles and both tracking separators | `NSToolbarDelegate.toolbarImmovableItemIdentifiers` (macOS 13+) |
| `allowsDisplayModeCustomization = false` — the toolbar is icon-only by design | `NSToolbar.allowsDisplayModeCustomization` (macOS 15+) |
| The two sidebar toggles share one `sidebarToggleItem(...)` helper instead of duplicated blocks | — |

Preserved: item identifiers, ordering, the centred `activityViewer`/`notificationItem` cluster, both
`NSTrackingSeparatorToolbarItem`s, `objcToggleFirstPanel`/`objcToggleLastPanel` wiring, and
`toggleToolbar()`'s workspace-state persistence.

### Split view — `CodeEditSplitViewController.swift`
- Removed the dead `#unavailable(macOS 26)` titlebar-separator guard and the dead 26/else branch in
  `splitViewDidResizeSubviews`.
- Kept AppKit’s existing navigator divider behavior and CodeEdit’s 272-point drag snap. The review identified that a proportional default could persist different sidebar widths at different window sizes.
- Unchanged: spring loading, `collapseBehavior`, haptic snapping, min width, and the
  `.splitViewWidth` / `.navigatorCollapsed` / `.inspectorCollapsed` persistence keys.

### Glass material — `GlassEffectView.swift` and consumers
`GlassEffectView` now wraps the full `NSGlassEffectView` surface: `style` (`.regular` / `.clear`),
`cornerRadius`, `tintColor`, and `effectIsInteractive`. `effectIsInteractive` is macOS 27 only
(`NSGlassEffectView.effectIsInteractive API_AVAILABLE(macos(27.0))`) and is enabled only where the glass
backs interactive controls.

| Surface | Before | After |
| --- | --- | --- |
| Editor tab strip capsule | non-interactive `NSGlassEffectView`, no own corner radius | `cornerRadius: 14`, `isInteractive: true` |
| Active editor tab | `NSGlassEffectView` or `EffectView(.contentBackground)` behind a runtime check | `NSGlassEffectView`, clipped by the tab capsule |
| Navigator / Inspector / utility panel tab bars | non-interactive glass capsule | `cornerRadius: 14`, `isInteractive: true` |

SwiftUI equivalents (`View.glassEffect`, `GlassEffectContainer`, `Glass.interactive()`) exist in the
macOS 27.2 SDK and were typechecked; `NSGlassEffectView` was kept because these bars already host a
dragged icon layout and a stable AppKit material avoids re-laying out the tab strip.

### Editor tab bar
- Editor options menu was a `Button` with an empty `Menu` overlaid on top and a `.borderlessButton` style.
  It is now a real `Menu` with a visible `slider.horizontal.3` label, `.menuStyle(.button)`, plus
  `.help` and `.accessibilityLabel("Editor Options")`. The old shape also made the menu's hit area a
  guess; the menu now owns its own label.
- Removed the tab-separator `EditorTabDivider` calls and every `.if(.tahoe)` branch in `EditorTabView`;
  the capsule clip, horizontal 1.5pt padding and circle close-button clip are now unconditional.
- Deleted the then-unused `inHoldingState` property.

Preserved: drag-to-reorder, drop targets, close-button gesture, middle-click close, tab history menus,
split-editor button, and the `TabBar` accessibility identifier.

### SegmentedControl
The hand-drawn text chips (custom `onTapGesture`, manual hover/press backgrounds, a nested
`SegmentedControlItem`) are replaced by a native macOS segmented `Picker` with `.labelsHidden()`,
`.controlSize(.small)` and `.tint(...)` for the `prominent` variant. Call site: the Source Control
navigator's Changes / History / Repository switch.

### Project navigator footer — `ProjectNavigatorToolbarBottom.swift`
The add-file menu labelled itself with an empty label and a background `Image` marked
`accessibilityHidden`, with the image also being the only thing drawn. It now uses a visible
`Image(systemName: "plus")` label with `.menuStyle(.button)` + `.borderless` button style, keeping
`.accessibilityLabel("Add Folder or File")` and `.accessibilityIdentifier("addButton")`.

### Status bar
- `.cursor(.resizeUpDown)` (a manual `NSCursor.push/pop` on hover) replaced with
  `.pointerStyle(.rowResize)` — the system idiom, no unbalanced cursor stack. API: `View.pointerStyle`
  (macOS 15+), `PointerStyle.rowResize`.
- Utility-area toggle adopts the active/inactive icon style and gains `.accessibilityLabel` and an
  `.isSelected` trait when the drawer is open. Keyboard shortcut and `open.drawer` command registration
  untouched.

### Settings
- `SettingsForm`: dropped `SwiftUIIntrospect` and its `scrollerInsets.top = 50` reach-in. Replaced with
  `.contentMargins(.top, 50, for: .scrollIndicators)`.
- The scroll-offset `GeometryReader` + `PreferenceKey` plumbing is replaced with
  `.onScrollGeometryChange(for: Bool.self)` (macOS 15+). This removes a preference-key write during view
  updates, which is a known source of the "Publishing changes from within view updates" warnings.
- `View+HideSidebarToggle`: `.toolbar(removing: .sidebarToggle)` (macOS 14+) replaces an introspect hack
  whose version list stopped at macOS 15, so it did nothing on macOS 27.

### Utility-area pane toolbar — `PaneToolbar.swift`
- Removed `.buttonStyle(.icon(size: 24))`. SwiftUI applies the innermost button style, and every call
  site already sets its own, so this outer style never took effect — it only implied a size that no
  button used.
- Added `controlSize(.small)`, an accessibility container, and a `static height` constant.

## What was not changed, on purpose
- `EditorTabBarView.height`, `StatusBarView.height`, the 242pt navigator minimum and the 272pt snap width:
  the compact split/editor layout the owner asked to keep.
- All menu anchors and item identifiers in the toolbar.
- All keyboard shortcuts (`Cmd-Shift-Y` for the utility area and the general keybinding set).
- All panel persistence keys and `WorkspaceDocument` state.
- Every accessibility identifier queried by the UI tests: `TabBar`, `UtilityArea`, `ProjectNavigator`,
  `addButton`, `terminal`, `terminalsList`, `terminalTab`, `terminal-area`, `CursorPositionLabel`,
  `WorkspacePanelTab-<title>`.
- Dependency manifests, `Package.resolved`, and runtime/model files.

## API evidence (checked against `MacOSX27.2.sdk` before use)
- `NSGlassEffectView`: `.style` (`NSGlassEffectView.Style` = `.regular` / `.clear`), `.cornerRadius`,
  `.tintColor`, `.effectIsInteractive` (`macos(27.0)`) — `NSGlassEffectView.h`.
- `NSToolbarItem`: `.label`, `.paletteLabel`, `.toolTip`, `.isBordered`, `.visibilityPriority` `.user`,
  `.style` (`macos(26.0)`) — `NSToolbarItem.h`.
- `NSToolbar`: `.displayMode`, `.allowsDisplayModeCustomization` (`macos(15.0)`),
  `.centeredItemIdentifiers` (`macos(13.0)`); delegate `toolbarImmovableItemIdentifiers` (`macos(13.0)`) —
  `NSToolbar.h`.
- `NSSplitViewItem`: `.preferredThicknessFraction`, `.collapseBehavior`, `.holdingPriority`.
- `NSSegmentedControl.Role` (`macos(27.0)`) is available but not used: SwiftUI's segmented `Picker` has no
  role hook, and the two-role distinction does not apply to a static section switcher.
- SwiftUI: `View.glassEffect(_:in:)`, `Glass.interactive(_:)`, `GlassEffectContainer`,
  `.pointerStyle(.rowResize)`, `.onScrollGeometryChange(for:of:action:)`,
  `.contentMargins(_:_:for:)` + `ContentMarginPlacement.scrollIndicators`,
  `.toolbar(removing: .sidebarToggle)`, `.buttonStyle(.accessoryBarAction)`.

## Verification performed in this worktree
- `xcrun swiftc -parse` on every changed file and on all 676 sources against the macOS 27.2 SDK: clean.
- `git diff --check`: clean.
- SwiftLint 0.59.1 (the pinned plugin binary) on all changed files with the repo config: clean.
- Full Debug `xcodebuild` (`-scheme CodeEdit -configuration Debug`, ad-hoc signed) with this code:
  `** BUILD SUCCEEDED **`, zero `error:` lines. Log:
  `~/phrog-workspace/_runner/CodeEdit-phase4-ui.t3.noindex/build2.log`.
- After the documented `Output`-folder workaround for the SwiftLint build-tool plugin, re-running the
  build reports the same success with no plugin failures.

## Handed to the parent
Not run here: unit tests, UI tests, and screenshots. Suggested targets and states:
1. `CodeEditUITests` — the panels, file-management, terminal and window-close tests, because the toolbar
   items, navigator footer and status bar changed. Every identifier they query was preserved.
2. Source Control navigator, Changes / History / Repository: the segmented control is now native. Light
   and dark. The four `SegmentedControl` snapshot tests are excluded from the default test plan, so they
   will not catch a rendering change — inspect visually.
3. Settings window at a normal and a narrow height: confirm the top fade appears at the same scroll
   position as before, top edge has the same 50pt indicator inset, and no "publishing changes from within
   view updates" warning is emitted while scrolling.
4. Editor tab strip: many tabs (overflow), active vs inactive tab, tab drag-reorder, and light/dark. Confirm
   the interactive glass responds on hover and the capsule still clips content.
5. Navigator and Inspector side tab bars plus the utility area: confirm the selected tab reads as selected
   and the glass capsule does not visually double-round.
6. Toolbar: narrow the window until items overflow, and confirm the overflow menu names items ("Navigator
   Sidebar", "Inspector Sidebar", "Branch", "Activity", "Notifications", "Tasks") and that the two sidebar
   toggles and tracking separators cannot be dragged out in customisation.
7. Double-click the navigator divider and enter full screen: confirm the 0.2 thickness fraction restores a
   sensible width.

## Remaining constraints and risks
- `preferredThicknessFraction = 0.2` changes the divider double-click target width; it is a judgement
  call, not measured against a design spec.
- `.contentMargins(.top, 50, for: .scrollIndicators)` is my read of the old `scrollerInsets.top = 50`;
  the two are closely related but not documented as identical.
- The settings fade now keys off `>= 20pt` past the top inset, replacing a `-20pt` preference threshold.
  The hysteresis is equivalent in direction but not identical at the boundary.
- Glass capsule + `NSGlassEffectView.cornerRadius` is redundant rounding; harmless if the clip wins, but a
  rendered inspection should confirm there is no halo at the corners.
- UI execution still needs the parent's unlocked-session run; nothing visual has been verified here.
