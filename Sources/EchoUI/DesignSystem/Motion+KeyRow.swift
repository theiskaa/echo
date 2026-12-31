import SwiftUI

extension Motion {
  /// How long the keys row's middle takes to swap the person's keys for the shortcut keys, or back, in seconds: one
  /// quick move, done before a second tap can come.
  static let keysSwapDuration = 0.18
  /// How far a page of the middle's keys moves as it swaps (``KeysSwapPage``): the leaving keys out and the coming
  /// keys in, a hint of travel that stays inside the card. The keys on the side rails rise as far as they come.
  static let keysSwapRise: CGFloat = 8

  /// The middle's keys swapping, and More's fill turning on or off with them, as one move on the strong curve.
  static var keysSwap: Animation {
    strong(keysSwapDuration)
  }
  /// The panel of the Mac's commands growing from the keys as it comes, with no give. Set by eye on film.
  static let panelGrows = Animation.spring(duration: 0.3, bounce: .zero)
  /// How long after a page came what it opens next is drawn unseen (``Rehearsal``): past the page's own coming, and
  /// before most people have found the button. Not measured.
  static let rehearsesAfter = Duration.milliseconds(600)
}
