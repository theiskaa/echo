import EchoUI

/// The trackpad's lesson as the pad shows it: its step's gesture and line, that it is only practice on the Mac named,
/// Skip, and where it is in its steps. Pure.
enum TrackpadLessonPresenter {
  /// The lesson at a step.
  ///
  /// - Parameters:
  ///   - step: The step under way.
  ///   - mac: The name of the Mac controlled.
  /// - Returns: What the pad shows.
  static func state(_ step: PadGesture, mac: String) -> TrackpadLessonState {
    TrackpadLessonState(
      gesture: step,
      line: line(step),
      short: short(step),
      note: MobileWords.lessonNote(mac),
      skip: MobileWords.lessonSkip,
      progress: MobileWords.lessonProgress(step.rawValue + 1, of: PadGesture.allCases.count)
    )
  }

  // The step's line, short.
  private static func short(_ step: PadGesture) -> String {
    switch step {
    case .move: MobileWords.lessonMoveShort
    case .click: MobileWords.lessonClick
    case .scroll: MobileWords.lessonScrollShort
    case .rightClick: MobileWords.lessonRightClickShort
    case .drag: MobileWords.lessonDragShort
    case .regrip: MobileWords.lessonRegripShort
    case .drop: MobileWords.lessonDrop
    }
  }

  // The step's line.
  private static func line(_ step: PadGesture) -> String {
    switch step {
    case .move: MobileWords.lessonMove
    case .click: MobileWords.lessonClick
    case .scroll: MobileWords.lessonScroll
    case .rightClick: MobileWords.lessonRightClick
    case .drag: MobileWords.lessonDrag
    case .regrip: MobileWords.lessonRegrip
    case .drop: MobileWords.lessonDrop
    }
  }
}
