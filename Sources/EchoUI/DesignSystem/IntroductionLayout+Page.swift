import SwiftUI

extension IntroductionLayout {
  /// Between a low room's two halves: the words, and the middle over the foot.
  static let halvesGap = Spacing.l
  /// The least left between the words or the middle and what is under them.
  static let clear = Spacing.l
  /// The least left between a page's words and its middle on iOS, as between the home's groups.
  static let overMiddle = HomeLayout.sectionGap
  /// The least of a page's middle that shows: in a room without it the whole page scrolls.
  static let leastMiddle: CGFloat = 96
  /// The words in a low room, as one group: between the mark and the title, and between the welcome's title and line.
  static let groupTitle = Spacing.l
  static let groupLine = Spacing.m
  /// The mark there: over the welcome in the Mac's low window and in iOS's, and over a page's words beside its middle.
  static let macGroupMark: CGFloat = 0.8
  static let groupMark: CGFloat = 1
  static let groupSmall: CGFloat = 0.42
  /// How far past the mark's square its rings' own square reaches on each side while Echo connects, of the mark's: at
  /// their widest they stay over the title's letters in every room, the nearest 1 pt over them in the Mac's.
  static let ringsPast = 0.1
  /// How far over the middle of the height a page's title starts beside its middle, which puts the mark, a title on
  /// one row and a line on two in the middle.
  static let besideTitle: CGFloat = 14
  /// The most that what scrolls fades over toward an edge with more of it past it, and how far what scrolls reaches out
  /// of its room, for a focus ring at its edge.
  static let scrollFade = Spacing.xxl
  static let scrollSlack = Spacing.xs

  /// The least of a page's height its foot leaves the rest, past which it scrolls with the rest: half, or three
  /// quarters where text is at an accessibility size, as its buttons then hide the Mac just found on an iPhone SE.
  ///
  /// - Parameter textSize: The person's text size.
  /// - Returns: The share.
  static func leastOverFoot(at textSize: DynamicTypeSize) -> CGFloat {
    textSize.isAccessibilitySize ? 0.75 : 0.5
  }

  /// A card's corner in a page's middle.
  static let cardCorner: CGFloat = 20
  /// Between a page's middle and the note under it, or the problem in its place.
  static let noteGap = Spacing.l
  /// The main button's width, the same on every page: on iOS as wide as the foot is.
  static let mainWidth: CGFloat? = Platform.pick(mac: macMain, mobile: nil)
  /// How small its words may get, of their size, before they are cut where they keep to one line: a long language's
  /// "Allow Screen Recording…", which takes 183 of its 192 points in English.
  static let mainLeast = 0.8
  /// Between the main button and the words under it, and those words' least size.
  static let quietGap: CGFloat = Platform.pick(mac: 4, mobile: 6)
  static let quietWidth: CGFloat = Platform.pick(mac: 140, mobile: 200)
  static let quietHeight: CGFloat = Platform.pick(mac: 32, mobile: 46)
  /// The least a foot takes down, as it keeps the place of the words under its main button.
  static let leastFoot = ControlLayout.introductionButton + quietGap + quietHeight
  /// The words under the main button while they are held.
  static let quietPressed = 0.5
  /// The round Back button, and its symbol.
  static let back: CGFloat = Platform.pick(mac: 40, mobile: 44)
  static let backSymbol = "chevron.backward"
  /// Whether Back is glass, over the page it floats on, or stands on the page beside the main button.
  static let backOnGlass = Platform.pick(mac: false, mobile: true)

  /// The sizes the Mac is drawn at where pairing ended.
  static let figure = Platform.pick(mac: DeviceFigure.message, mobile: .page)
  /// Whether a code is large and as wide as the page's middle: on the Mac it is the size it has elsewhere.
  static let asksLarge = Platform.pick(mac: false, mobile: true)
  /// Between the Mac's figure and what stands under it as pairing ends, and between that and the steps.
  static let tailGap = Spacing.xl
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
