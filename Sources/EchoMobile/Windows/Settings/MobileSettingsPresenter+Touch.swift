import EchoFront
import EchoUI

/// Touch in Settings on iOS: Pointing, how fingers point on a Mac the person picked no way for, as tiles, Trackpad
/// first, then Touch and Automatically, each with its way to point drawn on it, Automatically with both, and under
/// them what the chosen one does; Trackpad mode's settings, Speed, a slider of five steps from the slowest, Left Hand,
/// which stands the pad's corner on its left, and Dragging, which says when a drag drops: shortly after the lift, or
/// only at a tap; and Help, the row that opens the gestures and the one that plays the trackpad's lesson again. A
/// paired Mac's page has Pointing's choice for that Mac alone, as a menu, its first choice Default, which follows this
/// one, then Trackpad and Touch.
extension MobileSettingsPresenter {
  /// Pointing's choices in Settings › Touch, in their order: Trackpad, Touch, and Automatically, which leaves it to
  /// the window.
  private static let pointings: [TouchMode?] = [.trackpad, .touch, nil]
  /// Pointing's choices on a Mac's page, in their order: Default, which leaves it to Settings › Touch, then Trackpad
  /// and Touch.
  private static let macPointings: [TouchMode?] = [nil, .trackpad, .touch]
  /// Dragging's choices, in their order: a drag drops shortly after the lift, or holds until a tap.
  private static let dragLocks = [false, true]

  /// Settings' Touch, with one line under the choices, for the chosen one: what Trackpad or Touch does, or what
  /// Automatically picks on this device; the Macs with their own way, or where one Mac's way is set; Trackpad mode's
  /// settings; and Help.
  ///
  /// - Parameters:
  ///   - pointing: How the person chose that fingers point on a Mac with no pick; nil for Automatically.
  ///   - tracking: How fast the person set Trackpad mode's pointer to go.
  ///   - leftHanded: Whether the pad's corner stands on its left.
  ///   - dragLock: Whether a drag on the pad holds after its lift until a tap.
  ///   - macs: The Macs with their own way of pointing.
  ///   - here: The device it runs on, whose window Automatically goes by.
  /// - Returns: What it draws.
  static func touch(
    _ pointing: TouchMode?,
    tracking: TrackingSpeed,
    leftHanded: Bool = false,
    dragLock: Bool = false,
    macs: [MacPointing] = [],
    here: Here
  ) -> MobileTouchSettingsState {
    MobileTouchSettingsState(
      pointingTitle: MobileSettingsWords.pointing,
      pointing: PointingTilesState(
        title: MobileSettingsWords.pointing,
        choices: pointings.map { PointingTilesState.Choice(ways: ways($0), title: pointingWord($0)) },
        chosen: pointings.firstIndex(of: pointing) ?? .zero
      ),
      pointingLine: pointingLine(pointing, here: here),
      macs: macs.map(macRow),
      pointingFootnote: macs.isEmpty
        ? MobileSettingsWords.pointingForOneMac : MobileSettingsWords.pointingOwn(macs.map(\.name)),
      trackpadTitle: MobileSettingsWords.trackpadSettings,
      trackingSpeed: SliderRowState(
        title: MobileSettingsWords.trackingSpeed,
        steps: TrackingSpeed.allCases.count,
        step: tracking.rawValue,
        spoken: MobileSettingsWords.trackingStep(tracking.rawValue + 1, of: TrackingSpeed.allCases.count)
      ),
      leftHanded: SwitchRowState(
        title: MobileSettingsWords.leftHanded,
        detail: MobileSettingsWords.leftHandedDetail,
        isOn: leftHanded
      ),
      dragging: MenuRowState(
        title: MobileSettingsWords.dragging,
        choices: [MobileSettingsWords.dragDropsAfterLift, MobileSettingsWords.dragDropsOnTap],
        chosen: dragLocks.firstIndex(of: dragLock) ?? .zero
      ),
      helpTitle: MobileSettingsWords.help,
      gestures: MobileSettingsWords.gestures,
      playLesson: GestureWords.playLesson,
      lessonFootnote: GestureWords.lessonFootnote
    )
  }

  // The row of a Mac with its own way: to its page, or, for the Mac open now, that page's menu under its name.
  private static func macRow(_ mac: MacPointing) -> MacPointingState {
    var menu = mac.isOpen ? pointingMenu(picked: mac.way) : nil
    menu?.title = mac.name
    return MacPointingState(
      id: mac.choiceID,
      page: mac.id,
      name: mac.name,
      way: pointingWord(mac.way),
      menu: menu
    )
  }

  /// Pointing's menu on a paired Mac's page.
  ///
  /// - Parameter picked: The person's pick for the Mac; nil for Default.
  /// - Returns: What it draws.
  static func pointingMenu(picked: TouchMode?) -> MenuRowState {
    MenuRowState(
      title: MobileSettingsWords.pointing,
      choices: macPointings.map { $0.map(pointingWord) ?? MobileSettingsWords.pointingDefault },
      chosen: macPointings.firstIndex(of: picked) ?? .zero
    )
  }

  /// How fingers point, as Pointing's choice at `place` in Settings › Touch says.
  ///
  /// - Parameter place: The choice's place.
  /// - Returns: Trackpad or Touch; nil for Automatically, as for a place it doesn't have.
  static func pointing(_ place: Int) -> TouchMode? {
    pointings.indices.contains(place) ? pointings[place] : nil
  }

  /// Whether a drag holds until a tap, as Dragging's choice at `place` says.
  ///
  /// - Parameter place: The choice's place.
  /// - Returns: Whether it does; not for a place it doesn't have.
  static func dragLock(_ place: Int) -> Bool {
    dragLocks.indices.contains(place) ? dragLocks[place] : false
  }

  /// How fingers point on one Mac, as Pointing's choice at `place` on its page says.
  ///
  /// - Parameter place: The choice's place.
  /// - Returns: Trackpad or Touch; nil for Default, as for a place it doesn't have.
  static func macPointing(_ place: Int) -> TouchMode? {
    macPointings.indices.contains(place) ? macPointings[place] : nil
  }

  /// The name of a way to point: Trackpad, Touch or Automatically.
  ///
  /// - Parameter pointing: The way; nil for Automatically.
  /// - Returns: Its name.
  static func pointingWord(_ pointing: TouchMode?) -> String {
    switch pointing {
    case .trackpad: MobileSettingsWords.pointingTrackpad
    case .touch: MobileSettingsWords.pointingTouch
    case nil: MobileSettingsWords.pointingAutomatically
    }
  }

  // What stands under Pointing's choices: what the chosen way does, or what Automatically picks on this device.
  private static func pointingLine(_ pointing: TouchMode?, here: Here) -> String {
    switch pointing {
    case .trackpad: MobileSettingsWords.pointingTrackpadLine
    case .touch: MobileSettingsWords.pointingTouchLine
    case nil: MobileSettingsWords.pointingAutomaticallyLine(here)
    }
  }

  // What a choice's tile draws: its way to point, both of them for Automatically.
  private static func ways(_ pointing: TouchMode?) -> [PointingTilesState.Way] {
    switch pointing {
    case .trackpad: [.trackpad]
    case .touch: [.touch]
    case nil: [.trackpad, .touch]
    }
  }
}
