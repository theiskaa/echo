import SwiftUI

/// A corner card in a bottom corner of the room its host gives it, the trailing one unless said, which is the card's
/// own size: it fades in and out, and as what it shows changes, its words cross-fade while its glass takes the new
/// shape from the corner, all in one animation. With Reduce Motion on, each change shows at once. It tells its host
/// the card's height as it changes, for what stands over it. Where its host gives it a fit for its room, the card takes
/// it, and shows its words shorter where it is too tall so (``CornerCardFit``).
public struct CornerCardCorner: View {
  let state: CornerCardState?
  let side: HorizontalEdge
  let atTop: Bool
  let fit: CornerCardFit?
  let face: CornerCardFace
  let primary: () -> Void
  let cancel: () -> Void
  let measured: (CGFloat) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  /// Creates the corner.
  ///
  /// - Parameters:
  ///   - state: What the card shows, or nil for no card.
  ///   - side: Which corner it stands in; the trailing unless said.
  ///   - atTop: Whether it stands in a top corner rather than a bottom one; a bottom one unless said.
  ///   - fit: How the card fits the room given, where it fits the room at all: shown shorter where it is too tall so;
  ///     whole, as wide and as tall as its words need, unless said.
  ///   - face: What the card is drawn on; glass unless said.
  ///   - primary: Called when the person clicks its action.
  ///   - cancel: Called when the person cancels or dismisses it.
  ///   - measured: Told the card's height as it shows and as it changes; nobody unless said.
  public init(
    state: CornerCardState?,
    side: HorizontalEdge = .trailing,
    atTop: Bool = false,
    fit: CornerCardFit? = nil,
    face: CornerCardFace = .glass,
    primary: @escaping () -> Void,
    cancel: @escaping () -> Void,
    measured: @escaping (CGFloat) -> Void = { _ in }
  ) {
    self.state = state
    self.side = side
    self.atTop = atTop
    self.fit = fit
    self.face = face
    self.primary = primary
    self.cancel = cancel
    self.measured = measured
  }

  /// The view's content.
  public var body: some View {
    ZStack(alignment: corner) {
      if let state {
        card(state)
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

  // The card whole, or where its host asks and it doesn't fit, shorter.
  @ViewBuilder
  private func card(_ state: CornerCardState) -> some View {
    if let fit {
      ViewThatFits(in: .vertical) {
        CornerCard(state: state, fit: fit, face: face, primary: primary, cancel: cancel)
        CornerCard(state: state, fit: fit.shortened, face: face, primary: primary, cancel: cancel)
      }
    } else {
      CornerCard(state: state, face: face, primary: primary, cancel: cancel)
    }
  }

  private var corner: Alignment {
    switch (side, atTop) {
    case (.leading, false): .bottomLeading
    case (.trailing, false): .bottomTrailing
    case (.leading, true): .topLeading
    case (.trailing, true): .topTrailing
    }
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
