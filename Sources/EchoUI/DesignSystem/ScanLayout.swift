import SwiftUI

/// The page for adding a Mac on iOS, and the scan sheet after a read: the tick where the code was and the card that
/// waits on the Mac.
enum ScanLayout {
  /// Echo's icon at the top of the page for adding a Mac: as large as the tick that later stands where the code was, so
  /// it leads the page alone over its title.
  static let icon: CGFloat = 96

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
  /// The camera in the sheet for adding a Mac.
  static let camera: CGFloat = 320
  /// How small the camera shrinks to as it fades, giving way to the field for a Mac's name.
  static let cameraLeaves: CGFloat = 0.9
  /// The sheet's height before what it shows has been measured.
  static let firstHeight: CGFloat = 480

  /// The sheet's height where it fits what it shows, as on a phone: its bar, what stands under it, and a margin at its
  /// foot, of which the room the system keeps there, as over a phone's home indicator or a keyboard, is part. Sizes
  /// alone, so the height is the same however the page has moved. Nil while what it shows isn't laid out yet, or not
  /// at its least, as the camera and its words in a first report before layout, which would leave the sheet a sliver
  /// at the screen's foot.
  ///
  /// - Parameters:
  ///   - bar: The height of the sheet's bar.
  ///   - content: The height of what stands under it.
  ///   - least: The least that height is once laid out: the camera's, where it shows.
  ///   - foot: The room the system keeps at the sheet's foot.
  /// - Returns: The height, or nil for none yet.
  static func fittedHeight(bar: CGFloat, content: CGFloat, least: CGFloat, foot: CGFloat) -> CGFloat? {
    guard bar > .zero, content > .zero, content >= least else {
      return nil
    }
    let height = bar + content + max(Spacing.l - foot, .zero)
    return height.rounded()
  }
}
