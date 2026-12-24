import SwiftUI

/// How the Mac's introduction leaves: the page draws in from the whole window to where the card stands under it and
/// fades as it goes, its words first, so it uncovers the sidebar beside it. It comes back the same way, backwards.
struct DrawnBack: Transition {
  /// The card's insets in the window.
  let card: EdgeInsets

  func body(content: Content, phase: TransitionPhase) -> some View {
    content
      .modifier(DrawnBackFace(drawn: phase.isIdentity ? 0 : 1, card: card))
  }
}
