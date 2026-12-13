import SwiftUI

/// The mark a Touch mode hold shows under the finger, as the stage draws it without SwiftUI: a ring in the accent that
/// fills while the finger rests, then a word under it in the overlay chips' look saying what lifting will do, which
/// becomes the closed hand once the finger moves and drags.
public enum HoldMarkLook {
  /// The ring: wider than a tap's, so it shows round the fingertip.
  public static let ring: CGFloat = 56
  /// The ring's line.
  public static let line: CGFloat = 3
  /// How much of the accent the ring's unfilled track takes.
  public static let track: Float = 0.25
  /// How far into the hold's wait the ring begins to show, of the wait, so a tap shows no fill.
  public static let showsFrom = 0.3
  /// How long the ring takes to show from there, of the wait.
  public static let showsOver = 0.1
  /// How far the word stands under the ring.
  public static let wordGap: CGFloat = 6
  /// The word's capsule's padding across and down.
  public static let wordPadding = CGSize(width: 8, height: 3)
  /// The size of the word's type, and of the closed hand that takes its place.
  public static let wordSize: CGFloat = 12
  /// The word's ground: the overlay chips'.
  public static let ground = Palette.overlay
  /// The word's ink: the overlay chips'.
  public static let ink = Palette.overlayText
  /// The closed hand, as Trackpad mode draws the Mac's.
  public static let grab = "hand.raised.fill"
  /// How small the word grows from as the ring fills, of its size.
  public static let wordFrom: CGFloat = 0.8
  /// How long the word's spring takes as it comes: quick.
  public static let wordIn = 0.3
  /// How much give the word's spring has.
  public static let wordBounce: CGFloat = 0.2
}
