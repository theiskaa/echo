import EchoUI

/// Touch in Settings on iOS: Pointing, how fingers point on a Mac the person picked no way for, as tiles, Automatically
/// first, then Touch and Trackpad, each with the symbol the keys row's Pointing key wears for it, Automatically with
/// both; and the row that opens the gestures.
extension MobileSettingsPresenter {
  /// Pointing's choices, in their order: Automatically, which leaves it to the window, then Touch and Trackpad.
  private static let pointings: [TouchMode?] = [nil, .touch, .trackpad]

  /// Settings' Touch.
  ///
  /// - Parameter pointing: How the person chose that fingers point on a Mac with no pick; nil for Automatically.
  /// - Returns: What it draws.
  static func touch(_ pointing: TouchMode?) -> MobileTouchSettingsState {
    MobileTouchSettingsState(
      pointingTitle: MobileSettingsWords.pointing,
      pointing: ChoiceTilesState(
        title: MobileSettingsWords.pointing,
        choices: pointings.map { ChoiceTilesState.Choice(symbols: symbols($0), title: pointingWord($0)) },
        chosen: pointings.firstIndex(of: pointing) ?? .zero
      ),
      pointingFootnote: MobileSettingsWords.pointingFootnote,
      gestures: MobileSettingsWords.gestures
    )
  }

  /// How fingers point on a Mac with no pick, as Pointing's choice at `place` says.
  ///
  /// - Parameter place: The choice's place.
  /// - Returns: Touch or Trackpad; nil for Automatically, as for a place it doesn't have.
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

  // The symbols on a way's tile: the Pointing key's face for it, both of them for Automatically.
  private static func symbols(_ pointing: TouchMode?) -> [String] {
    switch pointing {
    case .touch: [KeyRowSymbols.mode]
    case .trackpad: [KeyRowSymbols.trackpadMode]
    case nil: [KeyRowSymbols.mode, KeyRowSymbols.trackpadMode]
    }
  }
}
