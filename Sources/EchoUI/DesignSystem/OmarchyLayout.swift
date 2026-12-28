import SwiftUI

/// The geometry of Omarchy's mark, in the 27 by 26 cells its makers draw it in, each line down the middle of its two
/// cells. Its frame's corners are rounded, one frame inside the other, so it stands beside the system's symbols of Macs
/// as one of them. The mark is Omarchy's own, Copyright (c) David Heinemeier Hansson, under the MIT licence.
enum OmarchyLayout {
  static let cells = CGSize(width: 27, height: 26)
  /// The mark's own line, two cells: at a row's size as thick as the system's symbols' beside it.
  static let line: CGFloat = 2
  /// The line where the mark is a page's figure, lighter as a thin symbol's is. Matched by eye, not measured.
  static let thinLine: CGFloat = 1.5
  /// From the outer frame's line to the inner one's.
  static let step: CGFloat = 4
  /// How round the outer frame's corners are, and the inner one's within them. Matched by eye, not measured.
  static let corner: CGFloat = 4
  static let innerCorner: CGFloat = 1.2
  /// Where the line that joins the frames at the top and the foot stands across, and the one at the side, down.
  static let joint = CGPoint(x: 13.5, y: 13)
  /// Where the outer frame's foot goes on after its gap, and the inner frame's top.
  static let footAfterGap: CGFloat = 17.5
  static let topAfterGap: CGFloat = 18.5
  /// How much of the height of a page's figure it takes: a square, it looks as large there as the wide Macs do.
  static let figureShare: CGFloat = 0.8
  /// Its side in a menu, in points.
  static let menu: CGFloat = 17
  /// The system's symbol whose room it takes, so it grows with the font and stands on its line as a symbol does.
  static let room = "square"
}
