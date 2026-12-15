import SwiftUI

/// The progress ring's sizes, where Echo draws it itself: as large as the system's smallest ring, which a Mac draws.
enum ProgressRingLayout {
  /// Its square.
  static let size: CGFloat = 14
  /// Its stroke's width.
  static let line: CGFloat = 2.5
  /// How strongly its track shows under the part done.
  static let track = 0.2
  /// Where it starts filling: its top, a quarter turn back from where a circle starts.
  static let start = Angle.degrees(-90)

  #if DEBUG
    /// The shares its preview shows it at.
    static let samples = [0, 0.1, 0.25, 0.5, 0.75, 1]
  #endif
}
