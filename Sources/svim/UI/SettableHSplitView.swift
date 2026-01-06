import SwiftUI

struct SettableHSplitView<Left: View, Right: View>: NSViewRepresentable {
    let initialLeftWidth: CGFloat
    let minLeftWidth: CGFloat
    let maxLeftWidth: CGFloat
    let left: Left
    let right: Right

    init(
        initialLeftWidth: CGFloat = 250,
        minLeftWidth: CGFloat = 200,
        maxLeftWidth: CGFloat = 500,
        @ViewBuilder left: () -> Left,
        @ViewBuilder right: () -> Right
    ) {
        self.initialLeftWidth = initialLeftWidth
        self.minLeftWidth = minLeftWidth
        self.maxLeftWidth = maxLeftWidth
        self.left = left()
        self.right = right()
    }

    func makeNSView(context: Context) -> NSSplitView {
        let split = NSSplitView()
        split.isVertical = true
        split.dividerStyle = .thin

        let leftHost = NSHostingView(rootView: left)
        let rightHost = NSHostingView(rootView: right)

        leftHost.translatesAutoresizingMaskIntoConstraints = false
        rightHost.translatesAutoresizingMaskIntoConstraints = false

        split.addArrangedSubview(leftHost)
        split.addArrangedSubview(rightHost)

        // Constraints so left respects min/max when user drags
        leftHost.widthAnchor.constraint(greaterThanOrEqualToConstant: minLeftWidth).isActive = true
        leftHost.widthAnchor.constraint(lessThanOrEqualToConstant: maxLeftWidth).isActive = true

        DispatchQueue.main.async {
            split.setPosition(initialLeftWidth, ofDividerAt: 0)
        }

        return split
    }

    func updateNSView(_ nsView: NSSplitView, context: Context) {
        // Update the hosted views
        if let leftHost = nsView.arrangedSubviews[0] as? NSHostingView<Left> {
            leftHost.rootView = left
        }
        if let rightHost = nsView.arrangedSubviews[1] as? NSHostingView<Right> {
            rightHost.rootView = right
        }
    }
}
