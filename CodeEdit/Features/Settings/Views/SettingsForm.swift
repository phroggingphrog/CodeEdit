//
//  SettingsForm.swift
//  CodeEdit
//
//  Created by Austin Condiff on 4/8/23.
//

import SwiftUI

struct SettingsForm<Content: View>: View {
    @Environment(\.colorScheme)
    private var colorScheme
    @Environment(\.controlActiveState)
    private var activeState
    @State private var isScrolledDown = false
    @ViewBuilder var content: Content

    var body: some View {
        NavigationStack {
            Form {
                content
            }
            .formStyle(.grouped)
            .contentMargins(.top, 50, for: .scrollIndicators)
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top >= 20.0
            } action: { _, scrolledDown in
                withAnimation {
                    isScrolledDown = scrolledDown
                }
            }
        }
        .safeAreaInset(edge: .top, spacing: -50) {
            EffectView(.menu)
                .opacity(isScrolledDown ? 0 : 1)
                .transaction { transaction in
                    transaction.animation = nil
                }
                .overlay(alignment: .bottom) {
                    LinearGradient(
                        gradient: Gradient(
                            colors: [.black.opacity(colorScheme == .dark ? 1 : 0.17), .black.opacity(0)]
                        ),
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: colorScheme == .dark || activeState == .inactive ? 1 : 2)
                    .padding(.bottom, colorScheme == .dark || activeState == .inactive ? -1 : -2)
                    .opacity(isScrolledDown ? 0 : 1)
                    .transition(.opacity)
                }
                .ignoresSafeArea()
                .frame(height: 0)
        }
    }
}

struct ViewOffsetKey: PreferenceKey {
    typealias Value = CGFloat
    static let defaultValue = CGFloat.zero
    static func reduce(value: inout Value, nextValue: () -> Value) {
        value += nextValue()
    }
}
