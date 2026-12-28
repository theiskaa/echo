import SwiftUI

extension Transaction {
  /// Whether this change is held still for the first picture alone, so its fade may still be let through, rather than
  /// on a page that stands still whole (``PageStandsStill``).
  @Entry var pictureHeld = false
}
