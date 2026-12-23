import SwiftUI

extension IntroductionLayout {
  /// The rooms on iOS the measures were drawn in, each with its height; every other room's are worked out from them
  /// (``IntroductionRoom``). An iPhone, 402 points wide.
  static let iPhoneHeight: CGFloat = 874
  static let iPhone = IntroductionMeasures(
    welcome: IntroductionMeasures.Mark(middle: 286, scale: 1.5),
    small: IntroductionMeasures.Mark(middle: 98, scale: 0.46),
    looking: IntroductionMeasures.Mark(middle: 372, scale: 1.05),
    waiting: IntroductionMeasures.Mark(middle: 400, scale: 1.5),
    ring: 60,
    welcomeTitle: 396,
    welcomeLine: 8,
    title: 138,
    line: 8,
    lifted: 138,
    middle: 28,
    finding: 500,
    side: 24,
    foot: 34,
    back: 76
  )
  /// iPhone Duo's cover, 466 points wide.
  static let coverHeight: CGFloat = 678
  static let cover = IntroductionMeasures(
    welcome: IntroductionMeasures.Mark(middle: 206, scale: 1.3),
    small: IntroductionMeasures.Mark(middle: 50, scale: 0.42),
    looking: IntroductionMeasures.Mark(middle: 262, scale: 0.92),
    waiting: IntroductionMeasures.Mark(middle: 300, scale: 1.3),
    ring: 60,
    welcomeTitle: 296,
    welcomeLine: 8,
    title: 82,
    line: 8,
    lifted: 82,
    middle: 18,
    finding: 366,
    side: 28,
    foot: 26,
    back: 28
  )
  /// An iPad on its side, 1180 points wide.
  static let iPadHeight: CGFloat = 820
  static let iPad = IntroductionMeasures(
    welcome: IntroductionMeasures.Mark(middle: 268, scale: 1.6),
    small: IntroductionMeasures.Mark(middle: 92, scale: 0.48),
    looking: IntroductionMeasures.Mark(middle: 366, scale: 1.1),
    waiting: IntroductionMeasures.Mark(middle: 396, scale: 1.6),
    ring: 60,
    welcomeTitle: 384,
    welcomeLine: 8,
    title: 134,
    line: 8,
    lifted: 134,
    middle: 48,
    finding: 494,
    side: 24,
    foot: 44,
    back: 46
  )
  /// iPhone Duo inside, 951 points wide.
  static let insideHeight: CGFloat = 669
  static let inside = IntroductionMeasures(
    welcome: IntroductionMeasures.Mark(middle: 206, scale: 1.4),
    small: IntroductionMeasures.Mark(middle: 50, scale: 0.42),
    looking: IntroductionMeasures.Mark(middle: 272, scale: 0.96),
    waiting: IntroductionMeasures.Mark(middle: 306, scale: 1.4),
    ring: 60,
    welcomeTitle: 304,
    welcomeLine: 8,
    title: 82,
    line: 8,
    lifted: 82,
    middle: 32,
    finding: 384,
    side: 24,
    foot: 26,
    back: 28
  )
  /// How much of the height a room has over the one its measures were drawn in goes over the page.
  static let tallerShare: CGFloat = 0.4
  /// Under this height a room is low, as an iPhone's on its side: the words stand in its leading half, the middle and
  /// the foot in the other.
  static let lowUnder: CGFloat = 500
  /// The one column of a wide room, a card's width; two stand beside each other where a page has two.
  static let column: CGFloat = 360
  /// The column at its widest in a room that isn't wide.
  static let narrowColumn = ViewerLayout.noteFootWidth
  /// The line under a title at its widest, in a wide room and in any other.
  static let wideWords: CGFloat = 420
  static let words: CGFloat = 330
  /// Between the two halves of a page's middle where they stand one under the other.
  static let stackedGap = Spacing.m
}
