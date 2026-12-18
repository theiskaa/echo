import CoreGraphics
import Foundation

/// The sizes of what stands over the Mac's picture that the picture's rules make room for: how far clear of a floating
/// keyboard the caret comes and where the view keeps it, the speaker in the card's top trailing corner, and the map of
/// the display while zoomed. The design system makes the one both front ends hand to the rules
/// (``PictureLook/tokens``); tests give their own.
public struct PictureLook: Equatable, Sendable {
  /// How far clear of a floating keyboard the caret comes to show.
  public var caretClearance: CGFloat
  /// Where the caret may go in what shows before the view follows it, and where it comes back to.
  public var caretZone: CaretZone
  /// The speaker's inset from the picture's top and trailing edges.
  public var soundInset: CGFloat
  /// The speaker's side.
  public var soundButton: CGFloat
  /// The room the map fits the display's shape into.
  public var map: CGSize
  /// How far in from the corner of what shows the map stands, which is also the room it keeps round the speaker.
  public var mapInset: CGFloat

  /// Creates the look.
  ///
  /// - Parameters:
  ///   - caretClearance: How far clear of a floating keyboard the caret comes.
  ///   - caretZone: Where the caret may go before the view follows it, and where it comes back to.
  ///   - soundInset: The speaker's inset from the picture's top and trailing edges.
  ///   - soundButton: The speaker's side.
  ///   - map: The room the map fits the display's shape into.
  ///   - mapInset: How far in from the corner of what shows the map stands.
  public init(
    caretClearance: CGFloat,
    caretZone: CaretZone,
    soundInset: CGFloat,
    soundButton: CGFloat,
    map: CGSize,
    mapInset: CGFloat
  ) {
    self.caretClearance = caretClearance
    self.caretZone = caretZone
    self.soundInset = soundInset
    self.soundButton = soundButton
    self.map = map
    self.mapInset = mapInset
  }
}
