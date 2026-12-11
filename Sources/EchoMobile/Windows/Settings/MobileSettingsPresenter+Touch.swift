import EchoFront
import EchoUI

/// Touch in Settings on iOS: Pointing, how fingers point on a Mac the person picked no way for, as tiles, Automatically
/// first, then Touch and Trackpad, each with its way to point drawn on it, Automatically with both; and the row that
/// opens the gestures. A paired Mac's page has the same choice for that Mac alone, as a menu, its first choice Default,
/// which follows this one.
extension MobileSettingsPresenter {
  /// Pointing's choices, in their order: Automatically, which leaves it to the window, or on a Mac's page Default,
  /// which leaves it to Settings › Touch, then Touch and Trackpad.
  private static let pointings: [TouchMode?] = [nil, .touch, .trackpad]

  /// Settings' Touch, with a line under the choices for each: what Automatically picks on this device, what Touch and
  /// Trackpad do, and where one Mac's way is set.
  ///
  /// - Parameters:
  ///   - pointing: How the person chose that fingers point on a Mac with no pick; nil for Automatically.
  ///   - here: The device it runs on, whose window Automatically goes by.
  /// - Returns: What it draws.
  static func touch(_ pointing: TouchMode?, here: Here) -> MobileTouchSettingsState {
    MobileTouchSettingsState(
      pointingTitle: MobileSettingsWords.pointing,
      pointing: PointingTilesState(
        title: MobileSettingsWords.pointing,
        choices: pointings.map { PointingTilesState.Choice(ways: ways($0), title: pointingWord($0)) },
        chosen: pointings.firstIndex(of: pointing) ?? .zero
      ),
      pointingFootnote: [
        MobileSettingsWords.pointingAutomaticallyLine(here),
        MobileSettingsWords.pointingTouchLine,
        MobileSettingsWords.pointingTrackpadLine,
        MobileSettingsWords.pointingForOneMac,
      ]
      .joined(separator: "\n"),
      gestures: MobileSettingsWords.gestures
    )
  }

  /// Pointing's menu on a paired Mac's page.
  ///
  /// - Parameter picked: The person's pick for the Mac; nil for Default.
  /// - Returns: What it draws.
  static func pointingMenu(picked: TouchMode?) -> MenuRowState {
    MenuRowState(
      title: MobileSettingsWords.pointing,
      choices: pointings.map { $0.map(pointingWord) ?? MobileSettingsWords.pointingDefault },
      chosen: pointings.firstIndex(of: picked) ?? .zero
    )
  }

  /// How fingers point, as Pointing's choice at `place` says, in Settings › Touch or on a Mac's page.
  ///
  /// - Parameter place: The choice's place.
  /// - Returns: Touch or Trackpad; nil for Automatically or Default, as for a place it doesn't have.
  static func pointing(_ place: Int) -> TouchMode? {
    pointings.indices.contains(place) ? pointings[place] : nil
  }

  /// The name of a way to point: Automatically, Touch or Trackpad.
  ///
  /// - Parameter pointing: The way; nil for Automatically.
  /// - Returns: Its name.
  static func pointingWord(_ pointing: TouchMode?) -> String {
    switch pointing {
    case .touch: MobileSettingsWords.pointingTouch
    case .trackpad: MobileSettingsWords.pointingTrackpad
    case nil: MobileSettingsWords.pointingAutomatically
    }
  }

  // What a choice's tile draws: its way to point, both of them for Automatically.
  private static func ways(_ pointing: TouchMode?) -> [PointingTilesState.Way] {
    switch pointing {
    case .touch: [.touch]
    case .trackpad: [.trackpad]
    case nil: [.touch, .trackpad]
    }
  }
}
