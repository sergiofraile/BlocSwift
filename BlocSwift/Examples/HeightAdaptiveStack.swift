//
//  HeightAdaptiveStack.swift
//  BlocSwift
//

import SwiftUI

/// Portrait container for screens that may be short — iPhone Duo's cover display
/// (~580pt usable under the navigation bar), iPhone SE, Stage Manager windows.
///
/// - Passes `dense: true` to `content` when the available height is below
///   `denseBelow`, so the example can tighten spacing and shrink hero elements.
/// - Fills the full height, so `Spacer`s still distribute on tall screens.
/// - Scrolls instead of clipping when even the dense layout doesn't fit.
struct HeightAdaptiveStack<Content: View>: View {
    var denseBelow: CGFloat = 640
    @ViewBuilder let content: (_ dense: Bool) -> Content

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                content(geo.size.height < denseBelow)
                    .centeredOnScreen(minHeight: geo.size.height, insets: geo.safeAreaInsets)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}

extension View {
    /// Centres the view on the screen rather than on what the safe area leaves over.
    ///
    /// On wide screens such as iPhone Duo's inner display, the navigation bar insets only
    /// the top and the status bar only the trailing edge, so content centred in the safe
    /// area sits visibly low and to the left. This mirrors each inset on the opposite side,
    /// giving up as much of that as the content needs to still fit. Compact widths are
    /// left as they are.
    ///
    /// The view fills the space offered, and is at least `minHeight` tall.
    /// Pass `insets` from inside a `ScrollView`, where the view can't read them itself.
    func centeredOnScreen(minHeight: CGFloat = 0, insets: EdgeInsets? = nil) -> some View {
        modifier(ScreenCentering(minHeight: minHeight, outerInsets: insets))
    }
}

private struct ScreenCentering: ViewModifier {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    let minHeight: CGFloat
    let outerInsets: EdgeInsets?
    @State private var ownInsets = EdgeInsets()

    func body(content: Content) -> some View {
        let isWide = horizontalSizeClass == .regular
        let insets = outerInsets ?? ownInsets
        MirroredInsets(
            minHeight: minHeight,
            leading: isWide ? max(0, insets.trailing - insets.leading) : 0,
            bottom: isWide ? max(0, insets.top - insets.bottom) : 0
        ) {
            content
        }
        .onGeometryChange(for: EdgeInsets.self, of: \.safeAreaInsets) { ownInsets = $0 }
    }
}

/// Pads the leading and bottom edges, but only with space the content doesn't need.
private struct MirroredInsets: Layout {
    var minHeight: CGFloat
    var leading: CGFloat
    var bottom: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let content = subviews.first else { return .zero }
        let width = proposal.width.map { max(0, $0 - leading) }
        let ideal = content.sizeThatFits(.init(width: width, height: nil))
        return CGSize(
            width: proposal.width ?? ideal.width + leading,
            height: proposal.height ?? max(minHeight, ideal.height)
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let content = subviews.first else { return }
        let ideal = content.sizeThatFits(.init(width: bounds.width - leading, height: nil))
        let padBottom = min(bottom, max(0, bounds.height - ideal.height))
        let size = CGSize(width: bounds.width - leading, height: bounds.height - padBottom)
        content.place(
            at: CGPoint(x: bounds.minX + leading + size.width / 2, y: bounds.minY + size.height / 2),
            anchor: .center,
            proposal: .init(size)
        )
    }
}
