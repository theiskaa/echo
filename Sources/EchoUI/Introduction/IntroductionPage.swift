import SwiftUI

/// One page of the introduction, whatever is in its middle, on every device: Echo's mark, the title and the line under
/// it, the middle it is given, a note or a problem, the buttons at the foot, Back, and the step marks. Every part
/// stands at one height on every page. The mark, the buttons, Back and the step marks stay from page to page, and only
/// what they say fades; the title, the line and the middle slide (``IntroductionSlide``). Within a page words fade in
/// their place, and what is under something that grows makes room with it. What doesn't fit scrolls in the middle, and
/// in the largest text the words with it, over a foot that stays unless it would take too much of the room
/// (``IntroductionLayout/leastOverFoot(at:)``). Every press, its middle's too, counts only as ``IntroductionPresses``
/// says. It measures its window's safe area itself, so nothing round it may ignore that.
struct IntroductionPage<Middle: View, Problem: View>: View {
  let frame: IntroductionFrameState
  let isPairing: Bool
  let rows: [String]
  let hasOpened: Bool
  let send: (MainEvent) -> Void
  let middle: (IntroductionMiddle, @escaping (MainEvent) -> Void) -> Middle
  let problem: (@escaping (MainEvent) -> Void) -> Problem

  @Environment(\.dynamicTypeSize) private var typeSize
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.introductionRules) private var rules
  // iOS's welcome in a wide room, at the size the system's text has grown it to.
  @ScaledMetric(relativeTo: .largeTitle) private var wideTitle = Typography.introductionWideSize
  @AccessibilityFocusState private var heard: Heard?
  @State private var way: IntroductionWay?
  // What the page's buttons do now. A key goes on pressing the action its button had when the button last drew
  // otherwise, measured on macOS 27, so an action looks here as it is pressed and never keeps an event of its own.
  @State private var current: IntroductionFrameState?
  @State private var presses = IntroductionPresses()

  /// Creates the page.
  ///
  /// - Parameters:
  ///   - frame: What it says, and its buttons.
  ///   - isPairing: Whether the middle is a Mac being paired (``IntroductionPairing``), a page of its own over the
  ///     step it began on.
  ///   - rows: What is listed in the middle, from the top: as it changes, no press counts for a moment.
  ///   - hasOpened: Whether nothing plays over the page any more: until then it takes no press.
  ///   - send: Takes what the person does.
  ///   - middle: Draws the middle in the room it has, and sends its presses through what it is given with that.
  ///   - problem: What stands under the middle in the note's place, as a warning, its presses sent the same way; the
  ///     frame's note is nil with it.
  init(
    frame: IntroductionFrameState,
    isPairing: Bool = false,
    rows: [String],
    hasOpened: Bool = true,
    send: @escaping (MainEvent) -> Void,
    @ViewBuilder middle: @escaping (IntroductionMiddle, @escaping (MainEvent) -> Void) -> Middle,
    @ViewBuilder problem: @escaping (@escaping (MainEvent) -> Void) -> Problem
  ) {
    self.frame = frame
    self.isPairing = isPairing
    self.rows = rows
    self.hasOpened = hasOpened
    self.send = send
    self.middle = middle
    self.problem = problem
  }

  var body: some View {
    GeometryReader { window in
      page(in: IntroductionRoom(window, rules: rules))
        .ignoresSafeArea()
    }
    .background(Colors.page, ignoresSafeAreaEdges: .all)
    .background {
      EscapeKey(title: frame.back?.title ?? frame.title, isOn: frame.escape != nil) {
        press(\.escape)
      }
    }
    .environment(\.introductionWay, way?.gone(to: stop))
    .environment(\.heldScale, Motion.held)
    .accessibilityElement(children: .contain)
    .onChange(of: stop, initial: true) {
      way = way?.gone(to: stop) ?? IntroductionWay(at: stop)
    }
    .onChange(of: frame, initial: true) { _, new in
      current = new
    }
    .onChange(of: ground, initial: true) { _, new in
      presses.land(on: new, at: .now)
    }
    .onChange(of: heading, initial: true) { old, new in
      hear(new, after: old)
    }
    .onChange(of: hasOpened) {
      heard = heading
    }
  }

  // The foot is one view over which the rest changes, so it stays whatever does; only where it would leave the rest too
  // little of the room does it scroll with it.
  private func page(in room: IntroductionRoom) -> some View {
    let least = room.size.height * IntroductionLayout.leastOverFoot(at: typeSize)
    return ViewThatFits(in: .vertical) {
      VStack(spacing: 0) {
        ViewThatFits(in: .vertical) {
          arranged(in: room)
          scrolling(in: room, hasFoot: false)
        }
        .frame(minHeight: least, idealHeight: least, maxHeight: .infinity)
        foot(across: room.buttons, in: room)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
      scrolling(in: room, hasFoot: true)
    }
    .frame(width: room.size.width, height: room.size.height)
    .overlay(alignment: .topLeading) {
      IntroductionBack(back: frame.back, place: room.back) {
        press(\.back?.event)
      }
      .accessibilitySortPriority(Order.back.rawValue)
    }
    .overlay(alignment: .top) {
      marks(in: room)
        .accessibilitySortPriority(Order.steps.rawValue)
    }
    .animation(move, value: frame)
  }

  private func arranged(in room: IntroductionRoom) -> some View {
    IntroductionArrangement(room: room, isWelcome: isWelcome, hasBack: frame.back != nil) {
      IntroductionMark(largest: room.measures.welcome.side, isBusy: frame.isBusy)
        // One mark that moves, down to the welcome once the words on its way are faint; with Reduce Motion one that
        // fades from its one place to the other.
        .id(reduceMotion ? isWelcome : nil)
        .transition(Motion.introductionSwap)
        .animation(
          Motion.introductionMove(still: reduceMotion, after: isWelcome ? Motion.introductionMarkWait : 0),
          value: isWelcome
        )
        .introductionPart(.mark)
      title(in: room)
        .introductionPart(.title)
      line(spins: !room.hasSmallMark)
        .introductionPart(.line)
      if !isWelcome {
        middle(in: room)
          .modifier(IntroductionPlace(room: room.size))
          .id(stop)
          .transition(IntroductionSlide(stop: stop, delay: Motion.introductionMiddle))
          .introductionPart(.middle)
      }
    }
    .coordinateSpace(.named(IntroductionPlace.space))
  }

  // A middle scrolls where it stands, and is the same view whether or not it needs to, so one that outgrows its room
  // goes on as it was. A message's figure goes first.
  @ViewBuilder private func middle(in room: IntroductionRoom) -> some View {
    if isPairing {
      ViewThatFits(in: .vertical) {
        told(in: room.middle(showsPicture: true))
        told(in: room.middle(showsPicture: false))
        IntroductionScroll {
          told(in: room.middle(showsPicture: false))
        }
      }
    } else {
      IntroductionScroll {
        told(in: room.middle(showsPicture: true))
      }
    }
  }

  private func scrolling(in room: IntroductionRoom, hasFoot: Bool) -> some View {
    IntroductionScroll {
      VStack(spacing: 0) {
        title(in: room)
        line(spins: true)
          .padding(.top, room.measures.line)
        if !isWelcome {
          told(in: room.scrolled)
            .id(stop)
            .transition(IntroductionSlide(stop: stop, delay: Motion.introductionMiddle))
            .padding(.top, IntroductionLayout.clear)
        }
        if hasFoot {
          foot(across: 0...room.scrolled.width, in: room)
            .padding(.top, IntroductionLayout.clear)
        }
      }
      .frame(width: room.scrolled.width)
      .frame(maxWidth: .infinity)
      .padding(.top, room.scrolledTop(hasBack: frame.back != nil))
    }
    .padding(.bottom, hasFoot ? 0 : IntroductionLayout.clear)
  }

  private func title(in room: IntroductionRoom) -> some View {
    FadingWords(frame.title, isEven: true)
      .font(titleFont(in: room))
      .tracking(isWelcome ? Typography.introductionWelcomeTracking : Typography.introductionTitleTracking)
      .foregroundStyle(Colors.label)
      .multilineTextAlignment(.center)
      .accessibilityAddTraits(.isHeader)
      .accessibilityFocused($heard, equals: heading)
      .accessibilitySortPriority(Order.title.rawValue)
      .id(stop)
      .transition(IntroductionSlide(stop: stop))
  }

  private func titleFont(in room: IntroductionRoom) -> Font {
    guard isWelcome else {
      return Typography.introductionTitle
    }
    let isWide = rules.pick(mac: false, mobile: room.isWide && !room.isBeside)
    return isWide ? Typography.introductionWide(wideTitle) : Typography.introductionWelcome
  }

  // The line, and while Echo connects where no mark says so, a spinner under it; the title says what it waits for.
  private func line(spins: Bool) -> some View {
    VStack(spacing: IntroductionLayout.clear) {
      FadingWords(frame.line, isEven: true)
        .font(isWelcome ? Typography.introductionWelcomeLine : Typography.introductionLine)
        .lineSpacing(isWelcome ? Typography.introductionWelcomeLeading : 0)
        .foregroundStyle(Colors.secondaryLabel)
        .multilineTextAlignment(.center)
        .accessibilitySortPriority(Order.line.rawValue)
      if spins, frame.isBusy {
        spinner
          .transition(.opacity)
          .accessibilityHidden(true)
      }
    }
    .id(stop)
    .transition(IntroductionSlide(stop: stop, delay: Motion.introductionLine))
  }

  // With Reduce Motion a still one, as the mark holds still then.
  @ViewBuilder private var spinner: some View {
    if reduceMotion {
      Image(systemName: "progress.indicator")
        .foregroundStyle(Colors.secondaryLabel)
    } else {
      ProgressView()
        .controlSize(.small)
    }
  }

  // The middle, then the note or the problem under it.
  private func told(in room: IntroductionMiddle) -> some View {
    VStack(spacing: 0) {
      middle(room, press)
      Group {
        if let note = frame.note {
          FadingWords(note)
            .font(Typography.introductionNote)
            .foregroundStyle(Colors.secondaryLabel)
            .multilineTextAlignment(.center)
        }
        problem(press)
      }
      .padding(.top, IntroductionLayout.noteGap)
      // Under the place, which is one view for both: over it, it is neither's as they come and go.
      .transition(Motion.introductionRise(still: reduceMotion))
      .modifier(IntroductionPlace())
    }
    .frame(width: room.width)
    .frame(maxWidth: .infinity)
    .accessibilityElement(children: .contain)
    .accessibilitySortPriority(Order.middle.rawValue)
  }

  private func foot(across lane: ClosedRange<CGFloat>, in room: IntroductionRoom) -> some View {
    IntroductionFoot(
      main: frame.main,
      quiet: frame.quiet,
      pressMain: { press(\.main?.event) },
      pressQuiet: { press(\.quiet?.event) }
    )
    .frame(width: lane.length)
    .padding(.leading, lane.lowerBound)
    .padding(.bottom, room.footInset)
    .accessibilityElement(children: .contain)
    .accessibilitySortPriority(Order.foot.rawValue)
  }

  @ViewBuilder private func marks(in room: IntroductionRoom) -> some View {
    if let steps = frame.steps, let top = room.steps {
      IntroductionStepMarks(steps: steps)
        .padding(.top, top)
        .transition(Motion.introductionSwap)
    }
  }

  private var move: Animation? {
    Motion.introductionMove(still: reduceMotion)
  }

  private var stop: IntroductionWay.Stop {
    IntroductionWay.Stop(place: frame.place, isPairing: isPairing)
  }

  private var ground: IntroductionPresses.Ground {
    IntroductionPresses.Ground(frame: frame, rows: rows, hasOpened: hasOpened)
  }

  private var isWelcome: Bool {
    stop.isWelcome
  }

  // What VoiceOver goes to: a page's title as the page comes, and each message's as pairing goes on.
  private var heading: Heard {
    Heard(stop: stop, title: frame.title)
  }

  // A new page, or a new message while pairing, takes VoiceOver to its title; new words within a page are said, and
  // VoiceOver stays where it is.
  private func hear(_ new: Heard, after old: Heard) {
    if new.stop == old.stop, new.title != old.title, !isPairing {
      AccessibilityNotification.Announcement(new.title)
        .post()
    } else {
      heard = new
    }
  }

  private func press(_ button: KeyPath<IntroductionFrameState, MainEvent?>) {
    if let event = current?[keyPath: button] {
      press(event)
    }
  }

  private func press(_ event: MainEvent) {
    if presses.count(at: .now) {
      send(event)
    }
  }

  private struct Heard: Hashable {
    let stop: IntroductionWay.Stop
    let title: String
  }

  // In what order VoiceOver reads the page, the last first.
  private enum Order: Double {
    case steps
    case back
    case foot
    case middle
    case line
    case title
  }
}

extension IntroductionPage where Problem == EmptyView {
  /// Creates a page with nothing in its note's place but the note.
  ///
  /// - Parameters:
  ///   - frame: What it says, and its buttons.
  ///   - isPairing: Whether the middle is a Mac being paired.
  ///   - rows: What is listed in the middle, from the top.
  ///   - hasOpened: Whether nothing plays over the page any more.
  ///   - send: Takes what the person does.
  ///   - middle: Draws the middle in the room it has, and sends its presses through what it is given with that.
  init(
    frame: IntroductionFrameState,
    isPairing: Bool = false,
    rows: [String],
    hasOpened: Bool = true,
    send: @escaping (MainEvent) -> Void,
    @ViewBuilder middle: @escaping (IntroductionMiddle, @escaping (MainEvent) -> Void) -> Middle
  ) {
    self.init(
      frame: frame,
      isPairing: isPairing,
      rows: rows,
      hasOpened: hasOpened,
      send: send,
      middle: middle,
      problem: { _ in EmptyView() }
    )
  }
}

#if DEBUG
  #Preview("Mac, 480 × 360") {
    IntroductionSample(room: PreviewStates.introductionRooms[0])
  }

  #Preview("Mac, 700 × 570") {
    IntroductionSample(room: PreviewStates.introductionRooms[1])
  }

  #Preview("Mac, 1120 × 728") {
    IntroductionSample(room: PreviewStates.introductionRooms[2])
  }

  #Preview("iPhone, 402 × 874") {
    IntroductionSample(room: PreviewStates.introductionRooms[3])
  }

  #Preview("iPhone on its side, 874 × 402") {
    IntroductionSample(room: PreviewStates.introductionRooms[4])
  }

  #Preview("iPad, 1180 × 820") {
    IntroductionSample(room: PreviewStates.introductionRooms[5])
  }

  #Preview("iPhone Duo's cover, 466 × 678") {
    IntroductionSample(room: PreviewStates.introductionRooms[6])
  }

  #Preview("iPhone Duo inside, 951 × 669") {
    IntroductionSample(room: PreviewStates.introductionRooms[7])
  }
#endif
