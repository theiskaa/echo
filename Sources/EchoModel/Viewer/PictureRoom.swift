import CoreGraphics
import Foundation

/// The room the Mac's picture has, with what stands at its foot: the keys row, the strip of typed text over it, and
/// Echo's own keyboard under them. The strip takes none of the picture's room and never moves the picture: where the
/// margin under the picture has the height, the strip stands ``gap`` under it and the row goes down under the strip,
/// the same with no row under the strip, and where it hasn't, the row stays at the room's foot and the strip stands
/// over the picture's foot, which the lift reckons with. At Fit the picture's room ends ``gap`` above the row, so the
/// picture fits and centres above the row with nothing of it covered or cut, whatever the display's shape, and has the
/// whole room again once the row goes. A keyboard takes none of the room: it comes and goes with every field, and each
/// new fit starts the Mac's picture afresh, so the picture keeps the fit it has and rises clear of the keyboard
/// instead. Past Fit the picture has all the room above the row's place at the room's foot, so all of it that shows can
/// be touched, and scrolls clear of a keyboard. At Fit the picture stands at the room's top only where a deck stands
/// under it (``DeckRule``), a keyboard is up, or a rail stands beside it; anywhere else it and the row under it are one
/// block, centred in the room. Where a fold runs across the room, the picture has the half above it, and the row and
/// the deck the half below. Pure.
public struct PictureRoom: Equatable, Sendable {
  /// The share of the room beside a picture that is before it where it stands centred: half.
  public static let centred: CGFloat = 0.5

  /// The whole room, as the window measures it.
  public var whole: CGSize
  /// The keys row's height, as it lays out; nil while it is hidden.
  public var row: CGFloat?
  /// The keys row's height with no keyboard up, where that is more: at larger text it stands on two lines, and on one
  /// over a keyboard. The picture's fit goes by it, so a keyboard changes nothing of the fit.
  public var rowAtRest: CGFloat
  /// How far up from the room's foot Echo's own keyboard reaches, or up over a fold across the room where what stands
  /// on the keyboard would lie on it; zero while none is up.
  public var keyboard: CGFloat
  /// How much the strip of typed text over the row takes, with its gap; zero while it doesn't show.
  public var strip: CGFloat
  /// Which side of the room the keys' rail stands beside it on, where the picture stands at the page's whole height
  /// between two (``StageStand``); nil while the bar and the row stand over and under it. Between the rails, Trackpad
  /// mode's pad is the picture itself.
  public var rail: StageStand.Side?
  /// Whether the room draws a deck under the picture where it has room for one: the trackpad while the person
  /// controls in Trackpad mode.
  public var deck: Bool
  /// The span of the room's height a fold across it takes, with its margins, while the device is partly open; nil for
  /// none.
  public var fold: ClosedRange<CGFloat>?
  /// The span of the room's width a fold down through it takes, with its margins, while the device is partly open; nil
  /// for none.
  public var foldDown: ClosedRange<CGFloat>?
  /// Whether the picture fills the room whatever its shape, as in full screen: as large as leaves nothing of the room
  /// bare, the rest of it past the room's sides. The least it shows at then is that, and there is no Fit.
  public var fills: Bool

  /// Creates the room.
  ///
  /// - Parameters:
  ///   - whole: The whole room, as the window measures it.
  ///   - row: The keys row's height, as it lays out; nil while it is hidden.
  ///   - rowAtRest: Its height with no keyboard up, where that is more.
  ///   - keyboard: How far up from the room's foot Echo's own keyboard reaches; zero while none is up.
  ///   - strip: How much the strip of typed text over the row takes, with its gap; zero while it doesn't show.
  ///   - rail: Which side of the room the keys' rail stands beside it on; nil for none.
  ///   - deck: Whether the room draws a deck under the picture where it has room for one.
  ///   - fold: The span of the room's height a fold across it takes; nil for none.
  ///   - foldDown: The span of the room's width a fold down through it takes; nil for none.
  ///   - fills: Whether the picture fills the room whatever its shape.
  public init(
    whole: CGSize,
    row: CGFloat? = nil,
    rowAtRest: CGFloat = 0,
    keyboard: CGFloat = 0,
    strip: CGFloat = 0,
    rail: StageStand.Side? = nil,
    deck: Bool = false,
    fold: ClosedRange<CGFloat>? = nil,
    foldDown: ClosedRange<CGFloat>? = nil,
    fills: Bool = false
  ) {
    self.whole = whole
    self.row = row
    self.rowAtRest = rowAtRest
    self.keyboard = keyboard
    self.strip = strip
    self.rail = rail
    self.deck = deck
    self.fold = fold
    self.foldDown = foldDown
    self.fills = fills
  }
}
