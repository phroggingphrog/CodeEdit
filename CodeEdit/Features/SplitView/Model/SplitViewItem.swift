//
//  SplitViewItem.swift
//  CodeEdit
//
//  Created by Wouter Hennen on 05/03/2023.
//

import SwiftUI
import Combine

class SplitViewItem: ObservableObject {

    var id: AnyHashable
    var item: NSSplitViewItem

    var collapsed: Binding<Bool>

    var cancellables: [AnyCancellable] = []

    var observers: [NSKeyValueObservation] = []

    init(child: _VariadicView.Children.Element) {
        nonisolated(unsafe) let unsafeChild = child
        self.id = unsafeChild.id
        self.item = NSSplitViewItem(viewController: NSHostingController(rootView: unsafeChild))
        self.collapsed = unsafeChild[SplitViewItemCollapsedViewTraitKey.self]
        self.item.canCollapse = unsafeChild[SplitViewItemCanCollapseViewTraitKey.self]
        self.item.isCollapsed = self.collapsed.wrappedValue
        self.item.holdingPriority = unsafeChild[SplitViewHoldingPriorityTraitKey.self]
        // Skip the initial observation via a dispatch to avoid a "updating during view update" error
        nonisolated(unsafe) let unsafeSelf = self
        DispatchQueue.main.async {
            unsafeSelf.observers = unsafeSelf.createObservers()
        }
    }

    private func createObservers() -> [NSKeyValueObservation] {
        [
            item.observe(\.isCollapsed) { [weak self] item, _ in
                self?.collapsed.wrappedValue = item.isCollapsed
            }
        ]
    }

    /// Updates a SplitViewItem.
    /// This will fetch updated binding values and update them if needed.
    /// - Parameter child: the view corresponding to the SplitViewItem.
    func update(child: _VariadicView.Children.Element) {
        let canCollapse = child[SplitViewItemCanCollapseViewTraitKey.self]
        let canAnimate = child[SplitViewItemCanAnimateViewTraitKey.self]
        let collapsed = child[SplitViewItemCollapsedViewTraitKey.self].wrappedValue
        let holdingPriority = child[SplitViewHoldingPriorityTraitKey.self]
        self.item.canCollapse = canCollapse
        nonisolated(unsafe) let unsafeSelf = self
        DispatchQueue.main.async {
            unsafeSelf.observers = []
            if canAnimate {
                unsafeSelf.item.animator().isCollapsed = collapsed
            } else {
                unsafeSelf.item.isCollapsed = collapsed
            }
            unsafeSelf.item.holdingPriority = holdingPriority
            unsafeSelf.observers = unsafeSelf.createObservers()
        }
    }
}
