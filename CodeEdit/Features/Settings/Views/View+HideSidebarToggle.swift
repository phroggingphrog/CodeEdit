//
//  View+HideSidebarToggle.swift
//  CodeEdit
//
//  Created by Austin Condiff on 4/5/23.
//

import SwiftUI

extension View {
    /// Removes the system-provided sidebar toggle from this view's toolbar.
    func hideSidebarToggle() -> some View {
        modifier(HideSidebarToggleViewModifier())
    }
}

struct HideSidebarToggleViewModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .toolbar(removing: .sidebarToggle)
    }
}
