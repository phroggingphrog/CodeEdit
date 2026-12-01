//
//  CodeEditWindowController+Toolbar.swift
//  CodeEdit
//
//  Created by Daniel Zhu on 5/10/24.
//

import AppKit
import SwiftUI
import Combine

extension CodeEditWindowController {
    internal func setupToolbar() {
        let toolbar = NSToolbar(identifier: "CodeEditWorkspaceToolbar")
        toolbar.delegate = self
        toolbar.displayMode = .iconOnly
        toolbar.allowsDisplayModeCustomization = false
        toolbar.centeredItemIdentifiers = [.activityViewer, .notificationItem]

        self.window?.titleVisibility = toolbarCollapsed ? .visible : .hidden
        self.window?.titlebarAppearsTransparent = true
        self.window?.toolbarStyle = .automatic
        self.window?.titlebarSeparatorStyle = .automatic
        self.window?.toolbar = toolbar
    }

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [
            .toggleFirstSidebarItem,
            .flexibleSpace,
            .taskSidebarItem,
            .sidebarTrackingSeparator,
            .branchPicker,
            .flexibleSpace,
            .activityViewer,
            .space,
            .notificationItem,
            .flexibleSpace,
            .itemListTrackingSeparator,
            .flexibleSpace,
            .toggleLastSidebarItem
        ]
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [
            .toggleFirstSidebarItem,
            .sidebarTrackingSeparator,
            .flexibleSpace,
            .space,
            .itemListTrackingSeparator,
            .toggleLastSidebarItem,
            .branchPicker,
            .activityViewer,
            .notificationItem,
            .taskSidebarItem
        ]
    }

    /// Tracking separators and the drawer toggles anchor the sidebar layout, so they stay put.
    func toolbarImmovableItemIdentifiers(_ toolbar: NSToolbar) -> Set<NSToolbarItem.Identifier> {
        [.toggleFirstSidebarItem, .toggleLastSidebarItem, .sidebarTrackingSeparator, .itemListTrackingSeparator]
    }

    func toggleToolbar() {
        toolbarCollapsed.toggle()
        workspace?.addToWorkspaceState(key: .toolbarCollapsed, value: toolbarCollapsed)
        updateToolbarVisibility()
    }

    func updateToolbarVisibility() {
        if toolbarCollapsed {
            window?.titleVisibility = .visible
            window?.title = workspace?.workspaceFileManager?.folderUrl.lastPathComponent ?? "Empty"
            window?.toolbar = nil
        } else {
            window?.titleVisibility = .hidden
            setupToolbar()
        }
    }

    // swiftlint:disable:next function_body_length
    func toolbar(
        _ toolbar: NSToolbar,
        itemForItemIdentifier itemIdentifier: NSToolbarItem.Identifier,
        willBeInsertedIntoToolbar flag: Bool
    ) -> NSToolbarItem? {
        switch itemIdentifier {
        case .itemListTrackingSeparator:
            guard let splitViewController else { return nil }

            return NSTrackingSeparatorToolbarItem(
                identifier: .itemListTrackingSeparator,
                splitView: splitViewController.splitView,
                dividerIndex: 1
            )
        case .toggleFirstSidebarItem:
            return sidebarToggleItem(
                identifier: .toggleFirstSidebarItem,
                label: "Navigator Sidebar",
                toolTip: "Hide or show the Navigator",
                symbolName: "sidebar.leading",
                action: #selector(self.objcToggleFirstPanel)
            )
        case .toggleLastSidebarItem:
            return sidebarToggleItem(
                identifier: .toggleLastSidebarItem,
                label: "Inspector Sidebar",
                toolTip: "Hide or show the Inspectors",
                symbolName: "sidebar.trailing",
                action: #selector(self.objcToggleLastPanel)
            )
        case .branchPicker:
            let toolbarItem = NSToolbarItem(itemIdentifier: .branchPicker)
            toolbarItem.label = "Branch"
            toolbarItem.paletteLabel = "Branch"
            toolbarItem.toolTip = "Switch Branch"
            let overflow = NSMenuItem(title: toolbarItem.label, action: nil, keyEquivalent: "")
            let branches = NSMenu(title: toolbarItem.label)
            branches.delegate = self
            overflow.submenu = branches
            toolbarItem.menuFormRepresentation = overflow
            toolbarItem.view = NSHostingView(
                rootView: ToolbarBranchPicker(
                    workspaceFileManager: workspace?.workspaceFileManager
                )
            )
            toolbarItem.isBordered = false
            return toolbarItem
        case .activityViewer:
            return activityViewerItem()
        case .notificationItem:
            return notificationItem()
        case .taskSidebarItem:
            guard let workspace,
                    let stop = StopTaskToolbarItem(workspace: workspace) else {
                return nil
            }
            let start = StartTaskToolbarItem(workspace: workspace)

            let group = NSToolbarItemGroup(itemIdentifier: .taskSidebarItem)
            group.label = "Tasks"
            group.paletteLabel = "Tasks"
            group.isBordered = true
            group.controlRepresentation = .expanded
            group.selectionMode = .momentary
            group.subitems = [stop, start]

            return group
        default:
            return NSToolbarItem(itemIdentifier: itemIdentifier)
        }
    }

    /// Bordered symbol item for the sidebar toggles. Standard trimming in `label` also names the
    /// item in the toolbar overflow menu and for VoiceOver.
    private func sidebarToggleItem(
        identifier: NSToolbarItem.Identifier,
        label: String,
        toolTip: String,
        symbolName: String,
        action: Selector
    ) -> NSToolbarItem {
        let toolbarItem = NSToolbarItem(itemIdentifier: identifier)
        toolbarItem.label = label
        toolbarItem.paletteLabel = label
        toolbarItem.toolTip = toolTip
        toolbarItem.isBordered = true
        toolbarItem.target = self
        toolbarItem.action = action
        toolbarItem.image = NSImage(
            systemSymbolName: symbolName,
            accessibilityDescription: label
        )?.withSymbolConfiguration(.init(scale: .large))
        return toolbarItem
    }

    private func notificationItem() -> NSToolbarItem? {
        let toolbarItem = NSToolbarItem(itemIdentifier: .notificationItem)
        toolbarItem.label = "Notifications"
        toolbarItem.paletteLabel = "Notifications"
        toolbarItem.toolTip = "Show notifications"
        guard let workspace else { return nil }
        let overflow = NSMenuItem(
            title: toolbarItem.label,
            action: #selector(toggleToolbarNotifications),
            keyEquivalent: ""
        )
        overflow.target = self
        toolbarItem.menuFormRepresentation = overflow
        let view = NSHostingView(rootView: NotificationToolbarItem().environmentObject(workspace))
        toolbarItem.view = view
        return toolbarItem
    }

    @objc
    private func toggleToolbarNotifications() {
        workspace?.notificationPanel.toggleNotificationsVisibility()
    }

    private func activityViewerItem() -> NSToolbarItem? {
        let toolbarItem = NSToolbarItem(itemIdentifier: NSToolbarItem.Identifier.activityViewer)
        toolbarItem.label = "Activity"
        toolbarItem.paletteLabel = "Activity"
        toolbarItem.visibilityPriority = .user
        guard let workspaceSettingsManager = workspace?.workspaceSettingsManager,
              let taskNotificationHandler = workspace?.taskNotificationHandler,
              let taskManager = workspace?.taskManager
        else { return nil }

        let view = NSHostingView(
            rootView: ActivityViewer(
                workspaceFileManager: workspace?.workspaceFileManager,
                workspaceSettingsManager: workspaceSettingsManager,
                taskNotificationHandler: taskNotificationHandler,
                taskManager: taskManager
            )
        )

        let weakWidth = view.widthAnchor.constraint(equalToConstant: 650)
        weakWidth.priority = .defaultLow
        let strongWidth = view.widthAnchor.constraint(greaterThanOrEqualToConstant: 200)
        strongWidth.priority = .defaultHigh

        NSLayoutConstraint.activate([
            weakWidth,
            strongWidth
        ])

        toolbarItem.view = view
        return toolbarItem
    }
}

extension CodeEditWindowController: NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        guard let sourceControl = workspace?.workspaceFileManager?.sourceControlManager else { return }
        for branch in sourceControl.orderedLocalBranches {
            let item = NSMenuItem(title: branch.name, action: #selector(switchToolbarBranch(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = branch
            item.state = branch == sourceControl.currentBranch ? .on : .off
            menu.addItem(item)
        }
    }

    @objc
    private func switchToolbarBranch(_ sender: NSMenuItem) {
        guard let branch = sender.representedObject as? GitBranch,
              let sourceControl = workspace?.workspaceFileManager?.sourceControlManager,
              branch != sourceControl.currentBranch else { return }
        Task {
            do {
                try await sourceControl.checkoutBranch(branch: branch)
            } catch {
                await sourceControl.showAlertForError(title: "Failed to checkout", error: error)
            }
        }
    }
}
