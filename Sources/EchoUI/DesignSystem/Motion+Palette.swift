import SwiftUI

extension Motion {
  /// The command palette coming where no on-screen keyboard comes with it, as with a hardware keyboard: its panel
  /// settling from a touch smaller at its top and its dim, together, on one spring with no bounce, as the system's own
  /// panels move. A spring takes over from wherever the last move stood, so ⌘K pressed again mid-way turns it back
  /// without a jump.
  static let paletteIn = Animation.spring(duration: 0.3, bounce: .zero)
  /// The command palette coming as the on-screen keyboard does: there at once, so its words lie over the picture's for
  /// a moment alone, while the keyboard rises under it and its rows end at the keyboard's top all the way.
  static let paletteShows = strong(0.16)
  /// How long after the palette came its field takes the keys the first time that brings up the on-screen keyboard: as
  /// long as it takes to come (``paletteShows``). The system readies its keyboard then, which held the app 160 to
  /// 320 ms on an iPhone 17 Pro's simulator, and what moves meanwhile would stop halfway.
  static let paletteKeysAfter = Duration.milliseconds(160)
  /// The command palette going: a short fade alone, as long as it took to come (``paletteShows``), so it is seen to go
  /// and what was run still shows soon after.
  static let paletteOut = paletteShows
  /// How long after the palette is gone a keyboard the page had up as it opened may take to come back: it was called up
  /// 140 to 230 ms after on an iPhone 17 Pro's simulator, and a page that gave its room up before that fell and rose.
  static let pageKeyboardWithin = Duration.milliseconds(500)
}
