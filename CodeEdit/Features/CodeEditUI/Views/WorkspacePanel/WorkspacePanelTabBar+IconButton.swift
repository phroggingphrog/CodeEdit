//
//  IconButton.swift
//  CodeEdit
//
//  Created by Khan Winter on 9/3/25.
//

import SwiftUI

extension WorkspacePanelTabBar {
    struct IconButton: View {
        let tab: Tab

        var position: SettingsData.SidebarTabBarPosition

        @Binding var selection: Tab?

        var body: some View {
            Button {
                selection = tab
            } label: {
                getSafeImage(named: tab.systemImage, accessibilityDescription: tab.title)
                    .font(.system(size: 13))
                    .help(tab.title)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(capsuleButtonStyle)
            .focusable(false)
            .accessibilityIdentifier("WorkspacePanelTab-\(tab.title)")
            .accessibilityLabel(tab.title)
            .accessibilityAddTraits(tab == selection ? [.isSelected] : [])
        }

        private func getSafeImage(named: String, accessibilityDescription: String?) -> Image {
            // We still use the NSImage init to check if a symbol with the name exists.
            if NSImage(systemSymbolName: named, accessibilityDescription: nil) != nil {
                return Image(systemName: named)
            } else {
                return Image(symbol: named)
            }
        }

        private var capsuleButtonStyle: CapsuleButtonStyle {
            if position == .side {
                .capsuleIcon(
                    isActive: tab == selection,
                    size: CGSize(width: 26, height: 40)
                )
            } else {
                .capsuleIcon(
                    isActive: tab == selection,
                    height: 28
                )
            }
        }
    }
}
