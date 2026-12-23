import SwiftUI

/// One page of the introduction, whatever is in its middle, on every device: Echo's mark, the title and the line
/// under it, the middle it is given, a note or a problem, the buttons at the foot and Back. The mark, the main button
/// and Back stay from page to page; the rest slides, and any change within a page only fades. What doesn't fit gives
/// way in turn: the pictures go, the middle scrolls, and in the largest text the whole page does, over a foot that
/// stays unless it would take more than half of the room. Every press, its middle's too, counts only as
/// ``IntroductionPresses`` says. It measures its window's safe area itself, so nothing round it may ignore that.
struct IntroductionPage<Middle: View, Problem: View>: View {
  let frame: IntroductionFrameState
  let steps: [IntroductionStep]
  let isPairing: Bool
  let inHalves: Bool
  let rows: [String]
  let hasOpened: Bool
  let send: (MainEvent) -> Void
  let middle: (IntroductionMiddle, @escaping (MainEvent) -> Void) -> Middle
  let problem: (@escaping (MainEvent) -> Void) -> Problem

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.introductionRules) private var rules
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
  ///   - steps: Every page there is, in order, which says from which side this one comes.
  ///   - isPairing: Whether the middle is a Mac being paired (``IntroductionPairing``), a page of its own over the
  ///     step it began on.
  ///   - inHalves: Whether the middle is two cards, to stand beside each other in a wide room. The Mac's always may.
  ///   - rows: The Macs listed in the middle, from the top: as they change, no press counts for a moment.
  ///   - hasOpened: Whether nothing plays over the page any more: until then it takes no press.
  ///   - send: Takes what the person does.
  ///   - middle: Draws the middle in the room it has, and sends its presses through what it is given with that.
  ///   - problem: What stands under the middle in the note's place, as a warning, its presses sent the same way; the
  ///     frame's note is nil with it.
  init(
    frame: IntroductionFrameState,
    steps: [IntroductionStep],
    isPairing: Bool = false,
    inHalves: Bool = false,
    rows: [String],
    hasOpened: Bool = true,
    send: @escaping (MainEvent) -> Void,
    @ViewBuilder middle: @escaping (IntroductionMiddle, @escaping (MainEvent) -> Void) -> Middle,
    @ViewBuilder problem: @escaping (@escaping (MainEvent) -> Void) -> Problem
  ) {
    self.frame = frame
    self.steps = steps
    self.isPairing = isPairing
    self.inHalves = inHalves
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
    .environment(\.introductionForward, way?.isForward(to: stop, in: steps) ?? true)
    .accessibilityElement(children: .contain)
    .onChange(of: stop, initial: true) {
      way?.go(to: stop)
      way = way ?? IntroductionWay(at: stop)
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

  // The page as drawn; or, where even its least doesn't fit, scrolling as a whole over the foot, or with it.
  private func page(in room: IntroductionRoom) -> some View {
    ViewThatFits(in: .vertical) {
      arranged(in: room)
      scrolling(in: room, footStays: true)
      scrolling(in: room, footStays: false)
    }
    .animation(reduceMotion ? Motion.reduced : Motion.introductionMove, value: stop)
    .frame(width: room.size.width, height: room.size.height)
    .overlay(alignment: .topLeading) {
      IntroductionBack(back: frame.back, place: room.back(hasQuiet: frame.quiet != nil)) {
        press(\.back?.event)
      }
      .accessibilitySortPriority(Order.back.rawValue)
    }
  }

  private func arranged(in room: IntroductionRoom) -> some View {
    IntroductionArrangement(room: room, frame: frame, isPairing: isPairing, inHalves: inHalves) {
      IntroductionMark(mark: frame.mark, largest: room.measures.largestMark, ring: room.measures.ring)
        // One mark that moves; with Reduce Motion one that fades from place to place.
        .id(reduceMotion ? stop : nil)
        .transition(.opacity)
        .introductionPart(.mark)
      title
        .introductionPart(.title)
      line
        .introductionPart(.line)
      ViewThatFits(in: .vertical) {
        told(in: middle(of: room, showsPicture: true))
        told(in: middle(of: room, showsPicture: false))
        ScrollView {
          told(in: middle(of: room, showsPicture: false))
            .padding(.vertical, IntroductionLayout.scrollFade)
        }
        .scrollBounceBehavior(.basedOnSize)
        .fadingEdges(top: IntroductionLayout.scrollFade, foot: IntroductionLayout.scrollFade)
      }
      .id(stop)
      .transition(IntroductionSlide(delay: Motion.introductionRest))
      .introductionPart(.middle)
      foot(in: room)
        .introductionPart(.foot)
    }
  }

  private func scrolling(in room: IntroductionRoom, footStays: Bool) -> some View {
    VStack(spacing: 0) {
      ScrollView {
        VStack(spacing: 0) {
          title
          line
            .padding(.top, room.measures.line)
          told(in: room.scrolled)
            .id(stop)
            .transition(IntroductionSlide(delay: Motion.introductionRest))
            .padding(.vertical, room.measures.middle)
          if !footStays {
            foot(in: room)
              .padding(.bottom, room.footInset(hasQuiet: frame.quiet != nil))
          }
        }
        .frame(width: room.scrolled.width)
        .frame(maxWidth: .infinity)
        .padding(.top, room.scrolledTop(hasBack: frame.back != nil))
      }
      .frame(minHeight: room.size.height / 2, idealHeight: room.size.height / 2, maxHeight: .infinity)
      if footStays {
        foot(in: room)
          .frame(width: room.scrolled.width)
          .padding(.bottom, room.footInset(hasQuiet: frame.quiet != nil))
      }
    }
  }

  private var title: some View {
    Text(frame.title)
      .font(isWelcome ? Typography.introductionWelcome : Typography.introductionTitle)
      .tracking(isWelcome ? Typography.introductionWelcomeTracking : Typography.introductionTitleTracking)
      .foregroundStyle(Colors.label)
      .multilineTextAlignment(.center)
      .fixedSize(horizontal: false, vertical: true)
      .accessibilityAddTraits(.isHeader)
      .accessibilityFocused($heard, equals: heading)
      .accessibilitySortPriority(Order.title.rawValue)
      .id(stop)
      .transition(IntroductionSlide())
  }

  private var line: some View {
    Text(frame.line)
      .font(isWelcome ? Typography.introductionWelcomeLine : Typography.body)
      .lineSpacing(isWelcome ? Typography.introductionWelcomeLeading : 0)
      .foregroundStyle(.secondary)
      .multilineTextAlignment(.center)
      .fixedSize(horizontal: false, vertical: true)
      .accessibilitySortPriority(Order.line.rawValue)
      .id(stop)
      .transition(IntroductionSlide(delay: Motion.introductionLine))
  }

  // The middle, then the note or the problem under it.
  private func told(in room: IntroductionMiddle) -> some View {
    VStack(spacing: 0) {
      middle(room, press)
      Group {
        if let note = frame.note {
          Text(note)
            .font(Typography.small)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
        }
        problem(press)
      }
      .padding(.top, IntroductionLayout.noteGap)
      .transition(Motion.introductionRise(still: reduceMotion))
    }
    .animation(reduceMotion ? Motion.reduced : Motion.introductionMove, value: frame.note)
    .frame(width: room.width)
    .accessibilityElement(children: .contain)
    .accessibilitySortPriority(Order.middle.rawValue)
  }

  private func foot(in room: IntroductionRoom) -> some View {
    IntroductionFoot(
      main: frame.main,
      quiet: frame.quiet,
      keepsQuiet: room.keepsQuiet(frame.quiet != nil),
      pressMain: { press(\.main?.event) },
      pressQuiet: { press(\.quiet?.event) }
    )
    .accessibilityElement(children: .contain)
    .accessibilitySortPriority(Order.foot.rawValue)
  }

  private func middle(of room: IntroductionRoom, showsPicture: Bool) -> IntroductionMiddle {
    room.middle(inHalves: inHalves, showsPicture: showsPicture, isUnderMark: isUnderMark).room
  }

  private var stop: IntroductionWay.Stop {
    IntroductionWay.Stop(step: frame.step, isPairing: isPairing)
  }

  private var ground: IntroductionPresses.Ground {
    IntroductionPresses.Ground(frame: frame, rows: rows, hasOpened: hasOpened)
  }

  private var isWelcome: Bool {
    frame.step == .welcome && !isPairing
  }

  private var isUnderMark: Bool {
    switch frame.mark {
    case .still, .looking, .waiting: true
    case .welcome, .small, .hidden: false
    }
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
  ///   - steps: Every page there is, in order.
  ///   - isPairing: Whether the middle is a Mac being paired.
  ///   - inHalves: Whether the middle is two cards, to stand beside each other in a wide room.
  ///   - rows: The Macs listed in the middle, from the top.
  ///   - hasOpened: Whether nothing plays over the page any more.
  ///   - send: Takes what the person does.
  ///   - middle: Draws the middle in the room it has, and sends its presses through what it is given with that.
  init(
    frame: IntroductionFrameState,
    steps: [IntroductionStep],
    isPairing: Bool = false,
    inHalves: Bool = false,
    rows: [String],
    hasOpened: Bool = true,
    send: @escaping (MainEvent) -> Void,
    @ViewBuilder middle: @escaping (IntroductionMiddle, @escaping (MainEvent) -> Void) -> Middle
  ) {
    self.init(
      frame: frame,
      steps: steps,
      isPairing: isPairing,
      inHalves: inHalves,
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

  #Preview("Mac, 860 × 608") {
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
