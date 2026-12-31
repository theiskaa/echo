import SwiftUI

/// The sizes of a visit's picture and what is drawn on it and in its place.
public enum ViewerLayout {
  /// A header control's capsule: on the Mac 10 inside the title band above and below it; on iOS's bar the least it
  /// takes, growing with its words.
  static let control: CGFloat = Platform.pick(mac: 32, mobile: 36)
  /// Whether the header's controls stand on glass, as they float on the Mac's card, or on the neutral fill, as on
  /// iOS's bar, whose ground is the page's own.
  static let controlsOnGlass = Platform.pick(mac: true, mobile: false)
  /// How far past a header control's segment or button it takes a touch: on iOS, as far as makes its capsule a
  /// finger's 44.
  static let controlTouchRoom: CGFloat = Platform.pick(mac: 0, mobile: Spacing.xs + Spacing.xxs)
  /// The inset of a header button's words inside its capsule, such as Disconnect's.
  static let capsulePadding: CGFloat = 14
  /// The control ring's width.
  public static let ring: CGFloat = 2
  /// How far outside the picture the control ring's edge starts as control begins on iOS, closing in onto it.
  public static let ringReach: CGFloat = 8
  /// The picture's edge while files dragged over it would go there: twice the control ring, so it reads over it.
  static let dropEdge: CGFloat = 4
  /// How strongly the picture is tinted while files dragged over it would go there.
  static let dropTint = 0.08
  /// The icon each item shows under the pointer as it is dragged out of the picture, as Finder's dragged icons are.
  public static let draggedIcon: CGFloat = 32
  /// A note's distance from the bottom while the corner card sits there.
  static let noteOverCard: CGFloat = 64
  /// How a bar shows Watch and Control beside the menu the controls fold into: two segments before it where the window
  /// is more than one column wide; one column wide, one round button beside it on a bar as wide as every phone upright
  /// or wider, and in the menu on a narrower one, or in larger text on one whose room the state's words then need.
  ///
  /// - Parameters:
  ///   - width: The bar's width, up to what the display reserves at its end.
  ///   - oneColumn: Whether the window is one column wide.
  ///   - size: The text's size.
  /// - Returns: How.
  static func modeSwitch(width: CGFloat, oneColumn: Bool, at size: DynamicTypeSize) -> ModeSwitch {
    guard oneColumn else {
      return .segments
    }
    return width >= (size > .large ? leastModesBarLarge : leastModesBar) ? .button : .menu
  }

  /// The width under which a bar more than one column wide has the middle width (``MobileBarLayout/middle``): an
  /// upright iPad, a window beside another app, one beside the list of Macs, or a Duo open, whose 951 pt hold a
  /// display's name and the controls but cut the Mac's own name to its first letters.
  static let middleBar: CGFloat = 1000
  /// The least width of a bar that shows Watch and Control by their words: every iPad upright, from an iPad mini's
  /// 744 pt; narrower, as beside another app, their symbols leave the Mac's name and state their room.
  static let wordsBar: CGFloat = 744
  /// The least width of a bar one column wide that shows Watch and Control as one button: every phone upright.
  static let leastModesBar: CGFloat = 375
  /// The same with text larger than usual: an iPhone 17e's 390 pt show Controlling whole beside three buttons at every
  /// size, and an iPhone SE's 375 pt and the room a folded Duo's clock leaves cut it a size or two up.
  static let leastModesBarLarge: CGFloat = 390
  /// A button in the group of a narrow bar's controls, Watch or Control and the View menu: a finger's 44
  /// each, side by side with no gap, as the system's own grouped bar buttons stand, in one glass capsule.
  static let barButton: CGFloat = 44
  /// The gap between the buttons of that group.
  static let barButtonGap: CGFloat = .zero
  /// The room at either end of that capsule, as the system leaves in its own.
  static let barGroupPadding = Spacing.xs
  /// The widest the display's name stands beside its symbol in iOS's bar, cut past it.
  static let displayNameWidth: CGFloat = 190
  static let statsWidth: CGFloat = 196
  /// How far down the stats card stands from the picture's top: on a Mac clear under the speaker in the same corner,
  /// and on iOS under the zoom map, the zoom hint's reach (``ZoomHintLook/foot``) and the files card, which stands
  /// above the stats where they fill the picture's foot, so none covers another.
  public static let statsTop: CGFloat = Platform.pick(
    mac: soundFoot + Spacing.xs,
    mobile: CornerCardLayout.inset + CornerCardLayout.stacked + CornerCardLayout.noteGap
  )
  /// How much lower the stats card stands on a Mac while the zoom map shows below the speaker, clear under it.
  public static let statsUnderMap = ZoomHintLook.foot
  static let statsTrailing: CGFloat = 12
  static let messageWidth: CGFloat = Platform.pick(mac: 380, mobile: 400)
  /// The Mac drawn over a viewer state, and the square it sits in.
  static let messageDevice: CGFloat = 64
  /// The figure's room in a visit's note: the connecting mark's with its rings, in whose middle the Mac stands once
  /// connecting gives way to a message, so the one takes the other's place.
  static let noteFigure = MainLayout.rings
  /// What a note's room leaves at its foot before its words begin in the middle of the rest: a page's lift on iOS, and
  /// nothing on the Mac's card.
  static let noteLift = Platform.pick(mac: 0, mobile: MainLayout.pageLift)
  /// The least left between a note's last line and the foot of the Mac's card, in a low window.
  static let noteEdge = Spacing.l
  /// The widest the buttons at a note's foot stand: any phone upright, across; held sideways, a button's own size.
  static let noteFootWidth: CGFloat = 440
  /// Under what a note offers at the page's foot, so it never touches the edge of a screen with no home indicator.
  static let noteFootBottom = Spacing.l
  /// How long new buttons at the foot take no tap: a double tap's time, so its second one never answers them.
  static let footSettles = Duration.milliseconds(400)
  /// The badge on the Mac's corner, and its symbol.
  static let messageBadge: CGFloat = 26
  static let messageBadgeIcon: CGFloat = 15
  /// The stage-coloured ring that cuts the badge out of the Mac behind it.
  static let badgeRing: CGFloat = 3
  /// Where the badge sits: 6 pt past the Mac's right edge, 4 pt up from its bottom.
  static let badgeOffset = CGSize(width: 6, height: -4)
  /// The gaps down a viewer state: the title to its line, the line to what follows it.
  static let bodyGap: CGFloat = 6
  static let actionsGap: CGFloat = 20
  static let actionGap = Platform.pick(mac: Spacing.s, mobile: 10)
  static let helpGap = Spacing.l
  static let waitingGap: CGFloat = 20
  static let doneGap = Spacing.m
  static let codeGap = Platform.pick(mac: Spacing.l, mobile: 20)
  /// Between the question about a code, the code, what comes after it and its answers, in the Mac's window.
  static let questionGap = Spacing.xl
  /// The largest text the question over a code is drawn at: past it the question and the code no longer stand over the
  /// two answers on an iPhone SE.
  static let questionText = DynamicTypeSize.accessibility3
  /// The tallest the words of a note fade as they scroll away over what stays at the page's foot.
  static let noteFade = Spacing.xxl
  /// Around the code.
  static let codeBoxPadding = Platform.pick(
    mac: EdgeInsets(top: 14, leading: 24, bottom: 14, trailing: 24),
    mobile: EdgeInsets(top: 16, leading: 40, bottom: 16, trailing: 40)
  )
  /// Around the code on a page as wide as an iPad's.
  static let pageCodePadding = EdgeInsets(top: 28, leading: 32, bottom: 28, trailing: 32)
  /// Whether the code stays on one line, shrinking where its room is narrow: on iOS, whose room can be as narrow as a
  /// phone's. The Mac's window is never too narrow for it.
  static let codeShrinks = Platform.pick(mac: false, mobile: true)
  /// The help line's width, narrower than the message's so it reads as a footnote.
  static let helpWidth: CGFloat = 320
  /// The password field at a locked Mac, a capsule as the Mac's own lock screen draws it, with the arrow that sends it
  /// inside: narrow in the Mac's window, as the lock screen's is, and as wide as the message on iOS, where a thumb
  /// reaches for it.
  static let unlockWidth: CGFloat = Platform.pick(mac: 264, mobile: messageWidth)
  /// The field's height: a control's in the Mac's window, a finger's on iOS.
  static let unlockHeight: CGFloat = Platform.pick(mac: 34, mobile: 52)
  /// From the field's leading edge to what is typed, and from the arrow to its trailing edge.
  static let unlockLead: CGFloat = Platform.pick(mac: 14, mobile: 20)
  static let unlockTrail: CGFloat = Platform.pick(mac: 4, mobile: 7)
  /// The round arrow inside the field, and its symbol.
  static let unlockArrow: CGFloat = Platform.pick(mac: 26, mobile: 38)
  static let unlockArrowGlyph = Font.system(size: Platform.pick(mac: 12, mobile: 16), weight: .bold)
  /// The field's edge once a try left the Mac locked, in red: thicker than a hairline, so the red reads.
  static let unlockMissEdge: CGFloat = 1.5
  /// From the words over it to the field.
  static let unlockTop = Platform.pick(mac: Spacing.l, mobile: Spacing.xxl)
  /// From the field to the note under it that it is still locked, and to the footnote.
  static let unlockNoteGap = Platform.pick(mac: Spacing.s, mobile: Spacing.m)
  /// How far the box shakes each way when a try leaves the Mac locked, as a password box shakes at a wrong password.
  static let unlockShake: CGFloat = 10
  /// On a phone held sideways a note's words stand beside what it has under them, a locked Mac's field, a code with
  /// its answers or the steps: this wide each, this far apart, or as far as a fold between them reaches, so nothing
  /// stands on the hinge; and how far apart what stands in the second one is, one over the other.
  static let besideColumn: CGFloat = 340
  static let besideLeast = Spacing.xxl * 2
  /// The least width of a short page beside the list whose note stands in two columns. One column wide, as most phones
  /// held sideways are, a note has the whole window and stands so at any width.
  static let besideLeastRoom = HomeLayout.emptyWideRoom
  static let besideStack = Spacing.l
  /// The least height of the room in which a locked Mac's password page keeps its figure: figure, words, field and
  /// footnote take about 300 pt, and as much as their gaps round them.
  static let unlockFigureRoom: CGFloat = 360
  /// How dark a paused picture is drawn while reconnecting.
  static let paused = 0.45
  static let icon: CGFloat = Platform.pick(mac: 14, mobile: 17)
  static let chipGap: CGFloat = 10
  /// How far Reconnecting's chip and the line under it keep from the picture's sides, and how the line's lines line
  /// up: clear of them and centred under the chip on iOS, where a narrow room may wrap them. On the Mac the line is one
  /// line, centred under the chip as it stands, with the picture's whole width for its room.
  static let pausedInset = Platform.pick(mac: 0, mobile: Spacing.xl)
  static let pausedLineAlignment = Platform.pick(mac: TextAlignment.leading, mobile: .center)
  /// The largest text size Reconnecting's chip and line take where the picture has no room for the person's: on iOS,
  /// one at which the whole line fits under the chip on a phone's picture. The Mac's text has one size.
  static let pausedLargestText = Platform.pick(mac: DynamicTypeSize.accessibility5, mobile: .accessibility1)
  static let pausedText = 0.85
  /// How strongly a help line's path is drawn: on iOS in the main text's colour, as the person must follow it, and the
  /// system's grey is 3.4:1 on white there.
  static let helpPath = Platform.pick(mac: Colors.secondaryLabel, mobile: Colors.label)
  static let statsLabel = 0.6
  static let statsRow: CGFloat = 18
  static let statsPadding: CGFloat = 10
  /// The speaker at the top right of the picture, on a Mac and between the rails of a phone held sideways: as large as
  /// the other round buttons over the picture, Show Map's.
  public static let soundButton = ZoomHintLook.button
  /// Its inset from the picture's top and trailing edges.
  public static let soundInset = Spacing.s
  /// How far across and down a press on the speaker reaches, about its middle: a finger's least target on iOS.
  static let soundReach = Platform.pick(mac: soundButton, mobile: ZoomHintLook.reach)
  /// The largest text size the speaker's symbol takes: past it the symbol outgrows its chip.
  static let soundLargestText = DynamicTypeSize.xxxLarge
  /// How far down the speaker reaches from the picture's top.
  public static let soundFoot = soundInset + soundButton
  /// The gap before the mark of a Mac's sound, after its name or where it stands, in the bar on iOS.
  static let soundMarkGap = Spacing.xs
  /// How far a tap reaches past the mark each way: with the symbol, a touch's least target.
  static let soundMarkReach: CGFloat = 14
  /// Between that mark and the one that the device saves, over the line's own gap.
  static let savingMarkGap = Spacing.xs

  /// How far a tap reaches past the sound's mark, or the saving one: the same each way, but where the other stands
  /// beside it only halfway there, so a tap between them is one's alone, and as much more on its other side.
  ///
  /// - Parameter side: The side the other mark is on; nil where it stands alone.
  /// - Returns: The reach on each side.
  static func markReach(beside side: HorizontalEdge?) -> EdgeInsets {
    var reach = EdgeInsets(
      top: soundMarkReach,
      leading: soundMarkReach,
      bottom: soundMarkReach,
      trailing: soundMarkReach
    )
    let halfway = (soundMarkGap + savingMarkGap) / 2
    let away = soundMarkReach * 2 - halfway
    switch side {
    case .leading: (reach.leading, reach.trailing) = (halfway, away)
    case .trailing: (reach.leading, reach.trailing) = (away, halfway)
    case nil: break
    }
    return reach
  }

  /// The speaker's symbol while the other Mac's sound can't be had.
  static let soundDimmed = 0.5

  /// The least room past a fold for what ``PastFold`` stands there; with less, as over a nearly square picture, it
  /// stays centred, whole. The least the lesson's card is given. Not measured.
  static let pastFoldLeast = TrackpadLessonLayout.cardRoom.width

  /// Where the room past a fold starts, for what has no place of its own (``PastFold``).
  ///
  /// - Parameters:
  ///   - divisions: The places the display reserves where it divides, with their margins, in the room's space.
  ///   - width: The room's width.
  /// - Returns: The start; zero with no fold down through the room, or too little room past it.
  static func pastFold(_ divisions: [CGRect], width: CGFloat) -> CGFloat {
    guard let fold = KeyRowParting.fold(divisions, width: width), width - fold.upperBound >= pastFoldLeast else {
      return .zero
    }
    return fold.upperBound
  }

  /// Whether a note's words stand beside what it has under them, a locked Mac's password field, a code with its answers
  /// or the steps, rather than over it: on a phone held sideways, whose room is too low for one under the other, but
  /// beside the list, where it is too narrow for two, or where a fold divides the room down its middle. A note with
  /// none of the three stands as ever, its words in the middle.
  ///
  /// - Parameters:
  ///   - note: The note.
  ///   - compactHeight: Whether the room is short, as a phone's held sideways is.
  ///   - oneColumn: Whether the window is one column wide.
  ///   - width: The room's width.
  ///   - divisions: The places the display reserves where it divides, with their margins.
  /// - Returns: Whether they stand beside it.
  static func noteBeside(
    _ note: ViewerMessage,
    compactHeight: Bool,
    oneColumn: Bool,
    width: CGFloat,
    divisions: [CGRect]
  ) -> Bool {
    let hasMore = note.unlock != nil || note.code != nil || !note.steps.isEmpty
    let hasWidth = oneColumn || width >= besideLeastRoom
    return hasMore && (compactHeight && hasWidth || KeyRowParting.fold(divisions, width: width) != nil)
  }

  /// Whether a note over what is under it shows its figure: a locked Mac's password page leaves it out in a room under
  /// ``unlockFigureRoom`` tall, as an iPhone SE's over its keyboard, where it would touch the bar, and a code does at
  /// an accessibility size, where the question and the code take a phone's room.
  ///
  /// - Parameters:
  ///   - note: The note.
  ///   - height: The height it stands in.
  ///   - largeText: Whether text is at an accessibility size.
  /// - Returns: Whether it does.
  static func noteShowsFigure(_ note: ViewerMessage, height: CGFloat, largeText: Bool) -> Bool {
    (note.unlock == nil || height >= unlockFigureRoom) && (note.code == nil || !largeText)
  }

  /// How far apart a note's words and what stands beside them are: as wide as a fold down the middle, so nothing
  /// stands on the hinge, and never less than ``besideLeast``.
  ///
  /// - Parameter divisions: The places the display reserves where it divides, with their margins.
  /// - Returns: The gap.
  static func besideGap(clear divisions: [CGRect]) -> CGFloat {
    let folds = divisions.filter { $0.height > $0.width }
    let widest = folds.map(\.width)
    return max(besideLeast, widest.max() ?? .zero)
  }

  /// The height a visit's note stands in: the room's, or only what is above a fold across it, so nothing stands on the
  /// hinge of a device open upright.
  ///
  /// - Parameters:
  ///   - height: The room's height.
  ///   - divisions: The places the display reserves where it divides, with their margins, in the room's space.
  /// - Returns: The height to stand in.
  static func noteRoom(_ height: CGFloat, clear divisions: [CGRect]) -> CGFloat {
    let across = divisions.filter { $0.width > $0.height && $0.minY > .zero && $0.minY < height }
    let tops = across.map(\.minY)
    return tops.min() ?? height
  }
}
