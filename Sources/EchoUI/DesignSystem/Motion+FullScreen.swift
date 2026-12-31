import SwiftUI

extension Motion {
  /// The picture growing from its card until it fills the glass, and shrinking back onto it, on a spring with no give,
  /// in seconds: as long as a window of the Mac's own takes to feel moved rather than swapped. Set by eye on film.
  public static let glassFills = 0.42
  /// One page giving way to the other as the picture on both begins to grow or shrink, in seconds: over while the move
  /// is still young, so the bar, the ring and the sides of one are never seen small on the other. Set by eye on film.
  public static let glassMeets = 0.14
  /// Both sides coming in as full screen begins, once the picture all but fills the glass: before that they would show
  /// small on it, as all of the page is still scaled. Set by eye on film.
  static let sidesArrive = sideIn.delay(glassFills * 0.6)
  /// What a side of full screen brings coming to its place as the finger that slid it in lifts: a spring with a touch
  /// of give, as it was thrown.
  static let sideIn = Animation.spring(duration: 0.38, bounce: 0.14)
  /// The same going back past the glass's edge, as the Mac is touched: out of the way at once, and never abrupt.
  static let sideOut = Animation.smooth(duration: 0.3)
  /// The sides going by themselves, or once the note that says how they work was read: slower, as nobody waits for
  /// them to go and the way they go says where they are.
  static let sidesRest = Animation.smooth(duration: 0.55)
}
