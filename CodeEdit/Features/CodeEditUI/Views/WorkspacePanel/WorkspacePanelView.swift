//
//  WorkspacePanelView.swift
//  CodeEdit
//
//  Created by Austin Condiff on 1/4/25.
//

import SwiftUI

struct WorkspacePanelView<Tab: WorkspacePanelTab, ViewModel: ObservableObject, BottomAccessory: View>: View {
    @ObservedObject var viewModel: ViewModel
    @Binding var selectedTab: Tab?
    @Binding var tabItems: [Tab]

    var sidebarPosition: SettingsData.SidebarTabBarPosition
    let padSideItemVertically: Bool
    let sideOnTrailing: Bool
    let sidebarPadding: () -> (Edge.Set, CGFloat)
    let bottomAccessory: BottomAccessory

    init(
        viewModel: ViewModel,
        selectedTab: Binding<Tab?>,
        tabItems: Binding<[Tab]>,
        sidebarPosition: SettingsData.SidebarTabBarPosition,
        padSideItemVertically: Bool = false,
        sideOnTrailing: Bool = false,
        sidebarPadding: @escaping () -> (Edge.Set, CGFloat) = { ([], 0) },
        @ViewBuilder bottomAccessory: () -> BottomAccessory
    ) {
        self.viewModel = viewModel
        self._selectedTab = selectedTab
        self._tabItems = tabItems
        self.sidebarPosition = sidebarPosition
        self.padSideItemVertically = padSideItemVertically
        self.sideOnTrailing = sideOnTrailing
        self.sidebarPadding = sidebarPadding
        self.bottomAccessory = bottomAccessory()
    }

    init(
        viewModel: ViewModel,
        selectedTab: Binding<Tab?>,
        tabItems: Binding<[Tab]>,
        sidebarPosition: SettingsData.SidebarTabBarPosition,
        padSideItemVertically: Bool = false,
        sidebarPadding: @escaping () -> (Edge.Set, CGFloat) = { ([], 0) },
        sideOnTrailing: Bool = false,
    ) where BottomAccessory == EmptyView {
        self.viewModel = viewModel
        self._selectedTab = selectedTab
        self._tabItems = tabItems
        self.sidebarPosition = sidebarPosition
        self.padSideItemVertically = padSideItemVertically
        self.sideOnTrailing = sideOnTrailing
        self.sidebarPadding = sidebarPadding
        self.bottomAccessory = EmptyView()
    }

    var body: some View {
        VStack(spacing: 0) {
            if let selection = selectedTab {
                selection
            } else {
                CEContentUnavailableView("No Selection")
            }
        }
        .safeAreaInset(edge: .leading, spacing: 0) {
            if sidebarPosition == .side && !sideOnTrailing {
                sideTabBar.padding(sidebarPadding().0, sidebarPadding().1)
            }
        }
        .safeAreaInset(edge: .trailing, spacing: 0) {
            if sidebarPosition == .side && sideOnTrailing {
                sideTabBar.padding(sidebarPadding().0, sidebarPadding().1)
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if sidebarPosition == .top {
                WorkspacePanelTabBar(items: $tabItems, selection: $selectedTab, position: sidebarPosition)
                    .padding(sidebarPadding().0, sidebarPadding().1)
            }
        }
        .clipped()
        .safeAreaInset(edge: .bottom, spacing: 0) {
            bottomAccessory
        }
    }

    @ViewBuilder private var sideTabBar: some View {
        WorkspacePanelTabBar(items: $tabItems, selection: $selectedTab, position: sidebarPosition)
            .padding(.vertical, padSideItemVertically ? 8 : 0)
            .padding(sideOnTrailing ? .trailing : .leading, 8)
    }
}
