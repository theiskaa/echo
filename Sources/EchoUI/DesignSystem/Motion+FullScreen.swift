import SwiftUI

extension Motion {
  /// The picture growing from its card until it fills the glass, and shrinking back onto it, on a spring with no give,
  /// in seconds: as long as a window of the Mac's own takes to feel moved rather than swapped. Set by eye on film.
  public static let glassFills = 0.42
  /// What a side of full screen brings coming to its place as the finger that slid it in lifts: a spring with a touch
  /// of give, as it was thrown.
  static let sideIn = Animation.spring(duration: 0.38, bounce: 0.14)
  /// The same going back past the glass's edge, as the Mac is touched: out of the way at once, and never abrupt.
  static let sideOut = Animation.smooth(duration: 0.3)
  /// Both sides going the first time, once the note that says how they work was read: slower, as the way they go says
  /// where they are.
  static let sidesTaught = Animation.smooth(duration: 0.55)
}
