//
//  SegmentedControl.swift
//  CodeEditModules/CodeEditUI
//
//  Created by Lukas Pistrol on 31.03.22.
//

import SwiftUI

/// A segmented control built on the native macOS segmented picker.
struct SegmentedControl: View {
    private var options: [String]
    private var prominent: Bool

    @Binding private var preselectedIndex: Int

    /// A view that creates a segmented control from an array of text labels.
    /// - Parameters:
    ///   - selection: The index of the current selected item.
    ///   - options: the options to display as an array of strings.
    ///   - prominent: A Bool indicating whether to use a prominent appearance instead
    ///   of the muted selection color. Defaults to `false`.
    init(
        _ selection: Binding<Int>,
        options: [String],
        prominent: Bool = false
    ) {
        self._preselectedIndex = selection
        self.options = options
        self.prominent = prominent
    }

    var body: some View {
        Picker("", selection: $preselectedIndex) {
            ForEach(options.indices, id: \.self) { index in
                Text(options[index])
                    .tag(index)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .controlSize(.small)
        .tint(prominent ? Color.accentColor : nil)
    }
}

#Preview {
    VStack {
        SegmentedControl(.constant(0), options: ["Changes", "History", "Repository"], prominent: true)
    }
    .padding()
    .frame(width: 320)
}
