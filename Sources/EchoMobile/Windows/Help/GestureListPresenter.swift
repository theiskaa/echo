import EchoFront
import EchoUI

/// Help › Gestures: the gestures of each way of pointing, Trackpad's and Touch's, in the order a person learns them,
/// what they want beside what their fingers do; then full screen's, as the person has its sides; under Trackpad's, the
/// way to the trackpad's lesson again; and at each way's end its longer ways, a drag's as Dragging has it, then how to
/// talk to type, how to find things on the Mac, what the glass doesn't do, where a keyboard's keys go, with the
/// person's control shortcut, and, as the person's keyboard choices have them, the trackpad's swipes with a key held
/// and the keys for switching apps and Spotlight. It opens on the way in use. Pure.
nonisolated enum GestureListPresenter {
  /// The list.
  ///
  /// - Parameters:
  ///   - keyboard: The person's choices for the keys.
  ///   - inUse: The way of pointing in use, whose gestures it opens on.
  ///   - dragLock: Whether a drag on the pad holds after its lift until a tap.
  ///   - fullScreen: Full screen as the person has it.
  ///   - here: The device it is read on, which decides where Trackpad's pad reaches.
  /// - Returns: The list.
  static func state(
    _ keyboard: KeyboardChoice,
    inUse: TouchMode = .trackpad,
    dragLock: Bool = false,
    fullScreen: FullScreenChoice = FullScreenChoice(),
    here: Here
  ) -> GestureListState {
    let drag = dragLock ? GestureWords.lockedDrag : GestureWords.tapDrag
    let swipes = keyboard.swipeKey.symbol.map(GestureWords.trackpadSwipes)
    let switches = keyboard.remaps ? GestureWords.switchApps : nil
    let keys = GestureWords.keys(keyboard.shortcut.shown)
    let always = [
      GestureWords.talk, GestureWords.talkSize, GestureWords.find, GestureWords.notOnGlass, GestureWords.shortcuts,
      GestureWords.zoom, keys, swipes, switches,
    ]
    .compactMap(\.self)
    let inFullScreen = GestureGroupState(title: GestureWords.inFullScreen, rows: sides(fullScreen))
    return GestureListState(
      title: GestureWords.title,
      close: GestureWords.close,
      trackpad: GestureWayState(
        name: GestureWords.trackpadWay,
        groups: [
          GestureGroupState(title: GestureWords.onPad, rows: onPad),
          GestureGroupState(title: GestureWords.onScreen, rows: withMoreFingers),
          inFullScreen,
        ],
        lesson: LessonAgainState(again: GestureWords.playLesson, footnote: GestureWords.lessonFootnote),
        notes: [GestureWords.padPicture(here), GestureWords.cornerRightClick, drag] + always
      ),
      touch: GestureWayState(
        name: GestureWords.touchWay,
        groups: [
          GestureGroupState(title: GestureWords.oneFinger, rows: oneFinger),
          GestureGroupState(title: GestureWords.moreFingers, rows: [movePicture] + withMoreFingers),
          inFullScreen,
        ],
        notes: [GestureWords.twoFingerRightClick] + always
      ),
      opensOnTouch: inUse == .touch
    )
  }

  // What one finger brings in from each side in full screen, what puts it away, and the way out.
  private static func sides(_ choice: FullScreenChoice) -> [GestureGroupState.Row] {
    let ways = [
      (brings: choice.trailing, by: GestureWords.byRightSide), (brings: choice.leading, by: GestureWords.byLeftSide),
    ]
    let brings = ways.filter { $0.brings != .nothing }
      .map { GestureGroupState.Row(want: FullScreenSettingsWords.name($0.brings), fingers: $0.by) }
    let away =
      switch choice.goes {
      case .touch: GestureWords.byTouchingMac
      case .rest: GestureWords.byResting
      case .slide: GestureWords.bySlidingBack
      }
    return brings + [
      .init(want: GestureWords.wantAway, fingers: away),
      .init(want: ViewerWords.exitFullScreen, fingers: GestureWords.byRoundButton),
    ]
  }

  // What a finger or two do on Trackpad mode's pad.
  private static let onPad: [GestureGroupState.Row] = [
    .init(want: GestureWords.wantMove, fingers: GestureWords.bySlide),
    .init(want: GestureWords.wantClick, fingers: GestureWords.byTap),
    .init(want: GestureWords.wantRightClick, fingers: GestureWords.byTwoFingerTap),
    .init(want: GestureWords.wantDrag, fingers: GestureWords.byHoldThenMove),
    .init(want: GestureWords.wantScroll, fingers: GestureWords.bySlideTwo),
  ]

  // What one finger does on the picture in Touch mode.
  private static let oneFinger: [GestureGroupState.Row] = [
    .init(want: GestureWords.wantClick, fingers: GestureWords.byTap),
    .init(want: GestureWords.wantRightClick, fingers: GestureWords.byHoldThenLift),
    .init(want: GestureWords.wantDrag, fingers: GestureWords.byHoldThenMove),
    .init(want: GestureWords.wantScroll, fingers: GestureWords.bySlide),
  ]

  // Touch mode's own, where two fingers scroll nothing.
  private static let movePicture = GestureGroupState.Row(
    want: GestureWords.wantMovePicture,
    fingers: GestureWords.bySlideTwo
  )

  // What two and three fingers do in either way of pointing.
  private static let withMoreFingers: [GestureGroupState.Row] = [
    .init(want: GestureWords.wantZoom, fingers: GestureWords.byPinch),
    .init(want: GestureWords.wantLookUp, fingers: GestureWords.byThreeFingerTap),
    .init(want: GestureWords.wantDesktops, fingers: GestureWords.byThreeSideways),
    .init(want: GestureWords.wantMissionControl, fingers: GestureWords.byThreeUp),
    .init(want: GestureWords.wantAppWindows, fingers: GestureWords.byThreeDown),
    .init(want: GestureWords.wantNotificationCenter, fingers: GestureWords.byTwoFromRight),
  ]
}
