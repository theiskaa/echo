import SwiftUI

/// A page over the whole window, part of its way back into the card (``DrawnBack``). It is all worked out from how far
/// it is, so a change with no animation takes it away in one frame.
struct DrawnBackFace: ViewModifier, Animatable {
  /// How far it is: 0 over the whole window, 1 where the card is, gone.
  var drawn: Double
  /// The card's insets in the window.
  let card: EdgeInsets

  // Off the main actor, as SwiftUI may read and set it there.
  nonisolated var animatableData: Double {
    get { drawn }
    set { drawn = newValue }
  }

  func body(content: Content) -> some View {
    content
      .opacity(max(0, 1 - drawn / Motion.drawnBackWords))
      .background(Colors.page, ignoresSafeAreaEdges: .all)
      .mask {
        RoundedRectangle(cornerRadius: corner, style: .continuous)
          .padding(insets)
          .ignoresSafeArea()
      }
      .opacity(1 - drawn)
  }

  private var insets: EdgeInsets {
    EdgeInsets(
      top: card.top * drawn,
      leading: card.leading * drawn,
      bottom: card.bottom * drawn,
      trailing: card.trailing * drawn
    )
  }

  // From the window's corner to the card's. Whole, it has none of its own: in full screen the window's are square.
  private var corner: CGFloat {
    drawn == 0 ? 0 : WindowChrome.windowRadius + (WindowChrome.cardRadius - WindowChrome.windowRadius) * drawn
  }
}
