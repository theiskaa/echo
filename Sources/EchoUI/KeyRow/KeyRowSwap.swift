import SwiftUI

/// The watching bar and the keys row giving way to each other (``KeyRowSlot``): their glass, which the two share, turns
/// from the one's into the other's, and what it holds comes as what it held is going (``KeyRowSwapFade``).
struct KeyRowSwap: Transition {
  func body(content: Content, phase: TransitionPhase) -> some View {
    content
      .opacity(phase.isIdentity ? 1 : 0)
      .environment(\.rowCardsShow, phase.isIdentity)
  }
}
