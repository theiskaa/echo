import SwiftUI

/// The scan sheet on iOS: its camera and the corners over it, and after a read the tick at its top and the card that
/// waits on the Mac.
enum ScanLayout {
  /// The tick after a read, in its ring: small enough that the chip under it stands clear of the card that
  /// waits on the Mac.
  static let tick: CGFloat = 80
  static let tickCorner: CGFloat = 20
  static let tickRing: CGFloat = 4
  static let tickIcon: CGFloat = 34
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
  static let camera: CGFloat = 300
  /// The camera's height on a phone held sideways: its frame whole, in what an iPhone SE's 375 pt leave under the
  /// sheet's bar.
  static let lowCamera: CGFloat = 240
  /// The widest how to scan spreads, so its lines come out near even.
  static let stepWidth: CGFloat = 290
  /// The largest text how to scan is drawn at.
  static let stepText = DynamicTypeSize.accessibility2
  /// The largest text at which the camera's page goes under a folded iPhone Duo's clock and still starts below it: the
  /// clock ends 151 pt down its simulator's screen and the words begin 165 pt down it at this size, 179 pt at two sizes
  /// less. Past it the sheet is so tall that they would meet.
  static let widestText = DynamicTypeSize.xxxLarge
  /// The corners over the camera that say where the code goes: the square they stand on, its corners' radius, how far
  /// each one's arms reach along the square's sides, and their stroke.
  static let frame: CGFloat = 188
  static let frameCorner: CGFloat = 28
  static let frameArm: CGFloat = 46
  static let frameLine: CGFloat = 3.5
  /// How small the camera shrinks to as it fades, giving way to the field for a Mac's name.
  static let cameraLeaves: CGFloat = 0.9
  /// The sheet's height before what it shows has been measured: with the camera, and with the field for a Mac's name
  /// alone, over what to type on two lines.
  static let firstHeight: CGFloat = 480
  static let firstNameHeight: CGFloat = 176

  /// Whether the camera's page takes the sheet's whole width, also beside what the system keeps at its side: the clock
  /// of a folded iPhone Duo, which only the sheet's bar meets there. Never where the page is low, as a phone's camera
  /// housing is at its side then.
  ///
  /// - Parameters:
  ///   - text: The text's size.
  ///   - isLow: Whether the window is as low as a phone held sideways.
  /// - Returns: Whether it does.
  static func takesWholeWidth(text: DynamicTypeSize, isLow: Bool) -> Bool {
    !isLow && text <= widestText
  }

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
