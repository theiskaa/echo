import SwiftUI

/// The card that shows what the pointer is on under one of the glass's round corners in full screen: the Mac's own
/// picture on it, edged in white as the system's magnifier is, so it reads as a look through the corner and not as a
/// window of the Mac's.
public enum CornerCardLook {
  /// Its size: three of the Mac's menus across, and as far down as the roundest glass's corner reaches.
  public static let size = CGSize(width: 196, height: 72)
  /// How far in from the glass's sides it stands, clear of the curve and of the pointer under it.
  public static let inset = CGSize(width: 66, height: 26)
  /// How much larger than the picture it shows it.
  public static let scale: CGFloat = 1.15
  /// Its corner.
  public static let corner = Radius.group
  /// Its edge.
  public static let edge = Color.white.opacity(0.9)
  /// The edge's width.
  public static let line: CGFloat = 2
  /// Its shadow.
  public static let shadow = Color.black.opacity(0.35)
  /// How far the shadow spreads.
  public static let shadowRadius: CGFloat = 14
  /// How far under the card it falls.
  public static let shadowDrop: CGFloat = 5
  /// How often what it shows is made anew while the Mac's screen changes: often enough for a menu that opens under it
  /// to come at once. Unmeasured; a screen that is still costs nothing.
  public static let beat = Duration.milliseconds(100)
}
