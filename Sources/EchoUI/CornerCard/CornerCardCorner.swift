import SwiftUI

/// A corner card in a bottom corner of the room its host gives it, the trailing one unless said, which is the card's
/// own size: it fades in and out, and as what it shows changes, its words cross-fade while its glass takes the new
/// shape from the corner, all in one animation. With Reduce Motion on, each change shows at once. It tells its host
/// the card's height as it changes, for what stands over it.
public struct CornerCardCorner: View {
  let state: CornerCardState?
  let side: HorizontalEdge
  let primary: () -> Void
  let cancel: () -> Void
  let measured: (CGFloat) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  /// Creates the corner.
  ///
  /// - Parameters:
  ///   - state: What the card shows, or nil for no card.
  ///   - side: Which bottom corner it stands in; the trailing unless said.
  ///   - primary: Called when the person clicks its action.
  ///   - cancel: Called when the person cancels or dismisses it.
  ///   - measured: Told the card's height as it shows and as it changes; nobody unless said.
  public init(
    state: CornerCardState?,
    side: HorizontalEdge = .trailing,
    primary: @escaping () -> Void,
    cancel: @escaping () -> Void,
    measured: @escaping (CGFloat) -> Void = { _ in }
  ) {
    self.state = state
    self.side = side
    self.primary = primary
    self.cancel = cancel
    self.measured = measured
  }

  /// The view's content.
  public var body: some View {
    ZStack(alignment: corner) {
      if let state {
        CornerCard(state: state, primary: primary, cancel: cancel)
          .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
          } action: { height in
            measured(height)
          }
          .transition(.opacity)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: corner)
    .animation(reduceMotion ? nil : Motion.strong(Motion.cardReshape), value: state)
  }

  private var corner: Alignment {
    side == .leading ? .bottomLeading : .bottomTrailing
  }
}

#if DEBUG
  #Preview("In its corner, light and dark") {
    LightAndDark(spacing: Spacing.l) {
      CornerCardCorner(state: PreviewStates.updateAvailable, primary: {}, cancel: {})
        .frame(width: CornerCardLayout.width, height: CornerCardLayout.width / 2)
        .background(.teal)
    }
  }

  #Preview("In the bottom left corner, light and dark") {
    LightAndDark(spacing: Spacing.l) {
      CornerCardCorner(state: PreviewStates.copiedFrom, side: .leading, primary: {}, cancel: {})
        .frame(width: CornerCardLayout.width, height: CornerCardLayout.width / 2)
        .background(.teal)
    }
  }
#endif
