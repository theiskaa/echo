import EchoModel

/// The actions run lately from the command palette, as this device keeps them: the latest first, at most ``most``,
/// each once. A display's row and Disconnect are never kept: a display is one Mac's own, and Return on a palette
/// just opened must never end a visit. Nor is Look Again, which is greyed while a look runs: kept, it would come back
/// to the top as the look ends, and Return would run it in place of the row that was lit. Kept as words, so a list
/// from another version reads what it can. Pure.
package enum PaletteRecents {
  /// The most kept, and shown.
  package static let most = 3

  /// The list after an action ran.
  ///
  /// - Parameters:
  ///   - action: The action run.
  ///   - recents: The list before, latest first.
  /// - Returns: The list with it first, once, at most ``most``; unchanged for an action never kept.
  package static func noting(_ action: PaletteAction, in recents: [PaletteAction]) -> [PaletteAction] {
    guard word(action) != nil else {
      return recents
    }
    let noted = [action] + recents.filter { $0 != action }
    return Array(noted.prefix(most))
  }

  /// The list as it is kept.
  ///
  /// - Parameter recents: The list, latest first.
  /// - Returns: Its words.
  package static func kept(_ recents: [PaletteAction]) -> [String] {
    recents.compactMap(word)
  }

  /// The list as it was kept, words it doesn't know left out.
  ///
  /// - Parameter kept: Its words.
  /// - Returns: The list, latest first, at most ``most``.
  package static func read(_ kept: [String]) -> [PaletteAction] {
    let read = kept.compactMap { word in actions.first { Self.word($0) == word } }
    return Array(read.prefix(most))
  }

  // Every action that may be kept.
  private static let actions: [PaletteAction] = [
    .sendFiles, .sendPhotos, .bringCopied, .toggleControl, .fit, .actualSize, .toggleSound, .toggleStats,
    .toggleKeys, .toggleKeyboard, .customizeKeys, .switchPointing, .gestures, .settings, .addMac, .openAnotherMac,
  ]

  // An action's word as kept; nil for one never kept.
  private static func word(_ action: PaletteAction) -> String? {
    switch action {
    case .sendFiles: "sendFiles"
    case .sendPhotos: "sendPhotos"
    case .bringCopied: "bringCopied"
    case .toggleControl: "toggleControl"
    case .fit: "fit"
    case .actualSize: "actualSize"
    case .toggleSound: "toggleSound"
    case .toggleStats: "toggleStats"
    case .toggleKeys: "toggleKeys"
    case .toggleKeyboard: "toggleKeyboard"
    case .customizeKeys: "customizeKeys"
    case .switchPointing: "switchPointing"
    case .gestures: "gestures"
    case .settings: "settings"
    case .addMac: "addMac"
    case .openAnotherMac: "openAnotherMac"
    case .showDisplay, .lookAgain, .disconnect: nil
    }
  }
}
