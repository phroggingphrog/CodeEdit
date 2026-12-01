//
//  GlassEffectView.swift
//  CodeEdit
//
//  Created by Khan Winter on 9/2/25.
//

import SwiftUI
import AppKit

/// Hosts an `NSGlassEffectView` so AppKit chrome can share the system glass material.
struct GlassEffectView: NSViewRepresentable {
    var tintColor: NSColor?
    var style: NSGlassEffectView.Style
    var cornerRadius: CGFloat
    /// Enables the system's interaction response. Use for glass that backs interactive controls.
    var isInteractive: Bool

    init(
        tintColor: NSColor? = nil,
        style: NSGlassEffectView.Style = .regular,
        cornerRadius: CGFloat = 0,
        isInteractive: Bool = false
    ) {
        self.tintColor = tintColor
        self.style = style
        self.cornerRadius = cornerRadius
        self.isInteractive = isInteractive
    }

    func makeNSView(context: Context) -> NSGlassEffectView {
        let view = NSGlassEffectView()
        apply(to: view)
        return view
    }

    func updateNSView(_ nsView: NSGlassEffectView, context: Context) {
        apply(to: nsView)
    }

    private func apply(to view: NSGlassEffectView) {
        view.style = style
        view.cornerRadius = cornerRadius
        view.effectIsInteractive = isInteractive
        view.tintColor = tintColor
    }
}
