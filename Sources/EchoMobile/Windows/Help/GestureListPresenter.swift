import EchoUI

/// Help › Gestures: each gesture on the Mac's picture in the order a person learns them, the Mac trackpad's own first,
/// then how Trackpad mode points, with a symbol for each motion; what the glass doesn't do; where a keyboard's keys go,
/// with the person's control shortcut; and, as the person's keyboard choices have them, the trackpad's swipes with a
/// key held and the keys for switching apps and Spotlight;
/// and the way to the trackpad's lesson again. Pure.
nonisolated enum GestureListPresenter {
  /// The list.
  ///
  /// - Parameter keyboard: The person's choices for the keys.
  /// - Returns: The list.
  static func state(_ keyboard: KeyboardChoice) -> GestureListState {
    let swipes = keyboard.swipeKey.symbol.map(GestureWords.trackpadSwipes)
    let switches = keyboard.remaps ? GestureWords.switchApps : nil
    let keys = GestureWords.keys(keyboard.shortcut.shown)
    let notes = [GestureWords.notOnGlass, GestureWords.shortcuts, GestureWords.zoom, keys, swipes, switches]
    return GestureListState(
      title: GestureWords.title,
      close: GestureWords.close,
      lines: lines,
      notes: notes.compactMap(\.self),
      lesson: lessonAgain
    )
  }

  // Each gesture, with the symbol for its motion.
  private static let lines: [GestureListState.Line] = [
    .init(symbol: "hand.tap", words: GestureWords.tap),
    .init(symbol: "hand.draw", words: GestureWords.slide),
    .init(symbol: "hand.point.up", words: GestureWords.holdStill),
    .init(symbol: "hand.point.up.left", words: GestureWords.hold),
    .init(symbol: "hand.point.up.left.and.text", words: GestureWords.tapDrag),
    .init(symbol: "scroll", words: GestureWords.scroll),
    .init(symbol: "contextualmenu.and.cursorarrow", words: GestureWords.rightClick),
    .init(symbol: "hand.pinch", words: GestureWords.pinch),
    .init(symbol: "arrow.up.and.down.and.arrow.left.and.right", words: GestureWords.pan),
    .init(symbol: "character.book.closed", words: GestureWords.lookUp),
    .init(symbol: "rectangle.on.rectangle", words: GestureWords.desktops),
    .init(symbol: KeyRowSymbols.missionControl, words: GestureWords.missionControl),
    .init(symbol: KeyRowSymbols.notificationCenter, words: GestureWords.notificationCenter),
    .init(symbol: KeyRowSymbols.trackpadMode, words: GestureWords.trackpad),
  ]

  /// The way to the trackpad's lesson again, which Settings › Touch has too.
  static let lessonAgain = LessonAgainState(
    title: GestureWords.lessonTitle,
    again: GestureWords.lessonAgain,
    footnote: GestureWords.lessonFootnote
  )
}
