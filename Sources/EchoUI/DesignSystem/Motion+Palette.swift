import SwiftUI

extension Motion {
  /// The command palette coming where no on-screen keyboard comes with it, as with a hardware keyboard: its panel
  /// settling from a touch smaller at its top and its dim, together, on one spring with no bounce, as the system's own
  /// panels move; with the on-screen keyboard they ride its own curve instead. A spring takes over
  /// from wherever the last move stood, so ⌘K pressed again mid-way turns it back without a jump.
  static let paletteIn = Animation.spring(duration: paletteInDuration, bounce: .zero)
  /// How long the palette takes to come, in seconds.
  static let paletteInDuration = 0.3
  /// How long the palette waits, unseen, for the on-screen keyboard its field brings up, before it comes alone, as
  /// when its field never took the keys: the keyboard tells it is coming well within it.
  static let paletteKeyboardWait = Duration.milliseconds(600)
  /// The command palette going: a short fade alone, so what was run shows soon after.
  static let paletteOut = strong(cardOut)
}
