import CoreGraphics
import Foundation

/// Where in what shows of the picture the caret may go before the view follows it, and where the view puts it back
/// then, as shares of what shows: a band the caret types along in stillness, and places a little back from the band's
/// edge, so a line typed moves the view once every few words rather than at every character. A caret on another line
/// comes back nearer the line's start, and one in a new place comes back a little in from its edge. The design system
/// makes the one both front ends hand to the rules (``PictureLook/tokens``); tests give their own.
public struct CaretZone: Equatable, Sendable {
  /// How far across what shows the caret goes, typing on, before the view follows it: past this share toward the
  /// trailing edge, or past one less it toward the leading edge.
  public var start: CGFloat
  /// Where across what shows the caret comes back to as the view follows it along its line: this share heading toward
  /// the trailing edge, or one less it heading toward the leading edge, leaving the words ahead in sight.
  public var land: CGFloat
  /// Where across what shows a caret on another line comes back to, past the band's leading edge, as at a line's
  /// start: most of the line ahead shows.
  public var lineStart: CGFloat
  /// How far down what shows the caret goes before the view follows it up, as a share.
  public var top: CGFloat
  /// How far down what shows the caret goes before the view follows it down, as a share.
  public var bottom: CGFloat
  /// Where across what shows a caret in a new place comes to, as a share.
  public var across: CGFloat
  /// Where down what shows a caret on another line or in a new place comes to, as a share.
  public var down: CGFloat
  /// The least a caret's edge moves, in the picture's points, that counts as a move: less is the same caret told again
  /// a little apart, which nothing reads.
  public var still: CGFloat
  /// How many of its own heights away a caret on another line can be and still be a line near the last: further is a
  /// new place.
  public var lines: CGFloat

  /// Creates the zone.
  ///
  /// - Parameters:
  ///   - start: How far across the caret goes before the view follows it.
  ///   - land: Where across the caret comes back to along its line.
  ///   - lineStart: Where across a caret on another line comes back to.
  ///   - top: How far down the caret goes before the view follows it up.
  ///   - bottom: How far down the caret goes before the view follows it down.
  ///   - across: Where across a caret in a new place comes to.
  ///   - down: Where down a caret on another line or in a new place comes to.
  ///   - still: The least move of a caret's edge that counts, in points.
  ///   - lines: How many of its heights away a caret is still on a near line.
  public init(
    start: CGFloat,
    land: CGFloat,
    lineStart: CGFloat,
    top: CGFloat,
    bottom: CGFloat,
    across: CGFloat,
    down: CGFloat,
    still: CGFloat,
    lines: CGFloat
  ) {
    self.start = start
    self.land = land
    self.lineStart = lineStart
    self.top = top
    self.bottom = bottom
    self.across = across
    self.down = down
    self.still = still
    self.lines = lines
  }
}
