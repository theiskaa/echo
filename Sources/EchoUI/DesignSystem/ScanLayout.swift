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
  /// The camera in the sheet for adding a Mac, as tall as it stands at the sheet's first height.
  static let camera: CGFloat = 320
  /// The sheet's first height before the camera and its words have been measured.
  static let firstHeight: CGFloat = 480
  /// The sheet's own space, where the foot of the camera's words is measured.
  nonisolated static let space = "scan sheet"
}
