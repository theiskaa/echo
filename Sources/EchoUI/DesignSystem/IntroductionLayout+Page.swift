import SwiftUI

extension IntroductionLayout {
  /// Between two halves beside each other: a page's two cards, or a low room's two halves.
  static let halvesGap = Spacing.l
  /// The least left between the words or the middle and what is under them.
  static let clear = Spacing.l
  /// From the waiting mark's middle to the words under it.
  static let underWaiting: CGFloat = 132
  /// The least of a page's middle that shows: in a room without it the whole page scrolls.
  static let leastMiddle: CGFloat = 96
  /// The words in a low room, as one group: between the mark and the title, and between the welcome's title and line.
  static let groupTitle = Spacing.l
  static let groupLine = Spacing.m
  /// The mark there: over the welcome in the Mac's low window and in iOS's, and over a page's words beside its middle.
  static let macGroupMark: CGFloat = 0.8
  static let groupMark: CGFloat = 1
  static let groupSmall: CGFloat = 0.42
  static let groupLooking: CGFloat = 0.92
  /// What scrolls fades over this at its two ends, and starts that far in.
  static let scrollFade = Spacing.m

  /// The line of a ring going out from the mark, at the ring's own size.
  static let ringLine: CGFloat = 1.5
  /// How large a ring is as it starts and as it goes, how much of it shows at its strongest, and how far through its
  /// time that is.
  static let ringFrom = 0.7
  static let ringTo = 3.4
  static let ringOpacity = 0.34
  static let ringRise = 0.12
  /// The rings held still, with Reduce Motion on: how large each is, clear of the mark, and how much of it shows.
  static let ringsStill = [1.4, 2.1, 2.8]
  static let ringStillOpacity = 0.2

  /// A card's corner in a page's middle.
  static let cardCorner: CGFloat = Platform.pick(mac: 14, mobile: 24)
  /// A card that is a choice, while it is held.
  static let choicePressed = 0.985
  /// Between a page's middle and the note under it, or the problem in its place.
  static let noteGap: CGFloat = Platform.pick(mac: 36, mobile: 16)
  /// Kept clear at the main button's sides, where Back stands level with it on the Mac.
  static let mainInset: CGFloat = Platform.pick(mac: back + Spacing.l, mobile: 0)
  /// Between the main button and the words under it, and those words' least size.
  static let quietGap: CGFloat = Platform.pick(mac: 2, mobile: 6)
  static let quietWidth: CGFloat = Platform.pick(mac: 140, mobile: 200)
  static let quietHeight: CGFloat = Platform.pick(mac: 32, mobile: 46)
  /// The words under the main button while they are held.
  static let quietPressed = 0.5
  /// The round Back button, and its symbol.
  static let back: CGFloat = Platform.pick(mac: 36, mobile: 44)
  static let backSymbol = "chevron.backward"
  /// Whether Back is glass, over the page it floats on, or stands on the page beside the main button.
  static let backOnGlass = Platform.pick(mac: false, mobile: true)

  /// The sizes the Mac is drawn at where pairing ended.
  static let figure = Platform.pick(mac: DeviceFigure.message, mobile: .page)
  /// Whether a code is large and as wide as the page's middle: on the Mac it is the size it has elsewhere.
  static let asksLarge = Platform.pick(mac: false, mobile: true)
  /// Between the Mac's figure and what stands under it as pairing ends, and between that and the steps.
  static let tailGap = Spacing.xl
  /// Round the words under the waiting mark, where the rings pass behind them.
  static let tailInset = EdgeInsets(top: 5, leading: 14, bottom: 5, trailing: 14)
  /// Where the code stands in the room under the words: in its middle on the Mac; on iOS one part of what is left over
  /// it to 1.4 under it, a little above the middle, where the eye takes it for the middle.
  static let codePlace = Platform.pick(
    mac: Alignment.center,
    mobile: Alignment(horizontal: .center, vertical: VerticalAlignment(AboveMiddle.self))
  )

  /// What a page's middle leaves over the first thing under a message's words: none here, where the page has its own
  /// room there.
  ///
  /// - Parameter message: The message.
  /// - Returns: The space its tail starts with (``MessageTail``).
  static func tailLead(_ message: ViewerMessage) -> CGFloat {
    if message.code != nil {
      ViewerLayout.codeGap
    } else if message.done != nil {
      ViewerLayout.doneGap
    } else if message.waiting != nil {
      ViewerLayout.waitingGap
    } else {
      message.help == nil ? 0 : ViewerLayout.helpGap
    }
  }

  // The same share of the height down in what is placed and in its room puts one part of what is left over it and 1.4
  // under it.
  private enum AboveMiddle: AlignmentID {
    static func defaultValue(in context: ViewDimensions) -> CGFloat {
      context.height / 2.4
    }
  }
}
