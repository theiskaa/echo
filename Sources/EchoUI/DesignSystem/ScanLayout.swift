import SwiftUI

/// The scan card on the page for adding a Mac on iOS, its drawing, and the scan sheet after a read: the tick where the
/// code was and the card that waits on the Mac. The drawing's parts are given in its own room, ``figure``, and drawn
/// at the scale its width has.
enum ScanLayout {
  /// The scan card's corner and its inset.
  static let heroCorner: CGFloat = 28
  static let heroInset = Spacing.l
  /// The drawing's room, and its corner.
  static let figure = CGSize(width: 322, height: 176)
  static let figureCorner: CGFloat = 20
  /// The Mac's screen in the drawing, with its menu bar across the top.
  static let mac = CGRect(x: 14, y: 14, width: 200, height: 132)
  static let macCorner: CGFloat = 10
  static let menuBar = CGRect(x: 14, y: 14, width: 200, height: 12)
  /// The sheet on the Mac's screen that shows the code, and the code on it.
  static let sheet = CGRect(x: 40, y: 48, width: 92, height: 88)
  static let sheetCorner: CGFloat = 10
  static let code = CGRect(x: 56, y: 60, width: 60, height: 60)
  static let codeCorner: CGFloat = 6
  /// The code's dark modules: its three corner squares, then a few between them.
  static let modules = [
    CGRect(x: 61, y: 65, width: 14, height: 14), CGRect(x: 97, y: 65, width: 14, height: 14),
    CGRect(x: 61, y: 101, width: 14, height: 14), CGRect(x: 80, y: 68, width: 5, height: 5),
    CGRect(x: 88, y: 76, width: 5, height: 5), CGRect(x: 80, y: 84, width: 9, height: 5),
    CGRect(x: 96, y: 88, width: 5, height: 9), CGRect(x: 84, y: 100, width: 5, height: 5),
    CGRect(x: 100, y: 102, width: 10, height: 5), CGRect(x: 92, y: 108, width: 5, height: 7),
  ]
  static let moduleCorner: CGFloat = 2
  /// The phone that scans, its screen, the viewfinder on it and the code it sees.
  static let phone = CGRect(x: 236, y: 30, width: 72, height: 132)
  static let phoneCorner: CGFloat = 16
  static let phoneScreen = CGRect(x: 242, y: 36, width: 60, height: 120)
  static let phoneScreenCorner: CGFloat = 11
  static let finder = CGRect(x: 250, y: 60, width: 44, height: 44)
  static let seen = CGRect(x: 263, y: 73, width: 18, height: 18)
  static let seenCorner: CGFloat = 3
  /// The phone's outline.
  static let outline: CGFloat = 2

  /// The tick where the code was read, in its ring.
  static let tick: CGFloat = 96
  static let tickCorner: CGFloat = 24
  static let tickRing: CGFloat = 4
  static let tickIcon: CGFloat = 40
  /// The chip that names the Mac scanned.
  static let chip: CGFloat = 32
  /// The card that waits on the Mac: its corner, its inset from the sheet's sides and foot, a device's tile and its
  /// symbol, and a dot between the two.
  static let cardCorner: CGFloat = 32
  static let cardInset = Spacing.s
  static let device: CGFloat = 54
  static let deviceCorner: CGFloat = 16
  static let deviceIcon: CGFloat = 26
  static let dot: CGFloat = 5

  /// A part of the drawing at the scale its width has.
  ///
  /// - Parameters:
  ///   - part: The part, in the drawing's own room.
  ///   - width: How wide the drawing is drawn.
  /// - Returns: The part as drawn.
  static func drawn(_ part: CGRect, in width: CGFloat) -> CGRect {
    let scale = width / figure.width
    return CGRect(x: part.minX * scale, y: part.minY * scale, width: part.width * scale, height: part.height * scale)
  }
}
