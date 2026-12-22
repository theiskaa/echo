import SwiftUI

/// What a corner card is drawn on: glass over a picture, which shows through it; or on iOS, where no picture tints it,
/// solid, with the edge of the keys' glass in the keys row's line.
public enum CornerCardFace: Hashable, Sendable {
  /// Liquid Glass, as wide as its words need.
  case glass
  /// A solid card, as wide as its words need.
  case card
  /// A solid card, as wide as the width offered.
  case solid
  /// A solid capsule in the keys row's line, at least as tall as the row and as wide as the width offered: solid as a
  /// keyboard or a line too long for the row brings it over the picture.
  case line(height: CGFloat)

  /// How the card's action is drawn: over a picture's glass the accent washes; elsewhere the one thing to do has it
  /// whole, while it waits for the person.
  ///
  /// - Parameters:
  ///   - mark: What the card's mark says.
  ///   - isQuiet: Whether the action is one to leave alone, as while an update goes on.
  /// - Returns: The button's kind.
  func action(_ mark: CornerCardState.Mark, isQuiet: Bool) -> CapsuleButtonStyle.Kind {
    switch (isQuiet, self, mark) {
    case (true, _, _): .quiet
    case (false, .card, .offered), (false, .solid, .offered), (false, .line, .offered): .primary
    case (false, _, _): .quietDefault
    }
  }
}
