//
//  PaneToolbar.swift
//  CodeEdit
//
//  Created by Austin Condiff on 5/31/23.
//

import SwiftUI

/// Bottom accessory toolbar for a utility pane. Items without an explicit style get the system
/// accessory-bar button treatment so hover, press and keyboard focus match the rest of the chrome.
struct PaneToolbar<Content: View>: View {
    static var height: CGFloat { 36 }

    @ViewBuilder var content: Content
    @EnvironmentObject var model: UtilityAreaTabViewModel
    @Environment(\.paneArea)
    var paneArea: PaneArea?

    var body: some View {
        HStack(alignment: .center, spacing: 5) {
            if shouldShowLeadingSection() {
                PaneToolbarSection {
                    Spacer()
                        .frame(width: 24)
                }
                .opacity(0)
            }
            content
            if shouldShowTrailingSection() {
                PaneToolbarSection {
                    Spacer()
                        .frame(width: 24)
                }
                .opacity(0)
            }
            if isTrailingItem() {
                Spacer().frame(width: 5)
            }
        }
        .buttonStyle(.accessoryBarAction)
        .controlSize(.small)
        .padding(.horizontal, 5)
        .frame(height: Self.height)
        .accessibilityElement(children: .contain)
    }

    private func shouldShowLeadingSection() -> Bool {
        model.hasLeadingSidebar
        && (
            ((paneArea == .main || paneArea == .mainLeading) && model.leadingSidebarIsCollapsed)
            || paneArea == .leading
        )
    }

    private func shouldShowTrailingSection() -> Bool {
        model.hasTrailingSidebar
        && (
            ((paneArea == .main || paneArea == .mainTrailing) && model.trailingSidebarIsCollapsed)
            || paneArea == .trailing
        )
    }

    private func isTrailingItem() -> Bool {
        paneArea == .trailing
         || (
            (paneArea == .main || paneArea == .mainTrailing)
            && (model.trailingSidebarIsCollapsed || !model.hasTrailingSidebar)
         )
    }
}
