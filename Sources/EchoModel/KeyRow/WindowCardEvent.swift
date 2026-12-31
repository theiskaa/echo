import CoreGraphics
import Foundation

/// What the person does with the card of the Mac's windows, and what of it is in sight.
public enum WindowCardEvent: Equatable, Sendable {
  /// The bar's button: the card opens, or closes.
  case toggle
  /// The card's Close, or VoiceOver's escape on it.
  case close
  /// Another look was chosen in its menu.
  case look(WindowCardLook)
  /// Zoom to Window was turned on or off in its menu.
  case zooms(Bool)
  /// A window was tapped, by its id.
  case open(UInt32)
  /// A display was tapped, by its id.
  case display(UInt32)
  /// A window came into sight in a tile, its picture this many pixels large; zero where it shows none.
  case sees(UInt32, CGSize, tile: UUID)
  /// The tile a window was in went: out of sight, or for another tile, which may have come before it went.
  case loses(UInt32, tile: UUID)
}
