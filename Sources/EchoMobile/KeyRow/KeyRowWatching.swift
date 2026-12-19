import EchoUI

/// What the keys row does as the person watches, where it stands under the trackpad with every key but Actions quiet:
/// nothing of it goes to the Mac, and a key tapped or chosen with VoiceOver asks for the tip that says how its keys
/// go, never taking control by itself. Actions, the tip's buttons and the row's own layout go on as ever. Pure.
nonisolated enum KeyRowWatching {
  /// What a row event becomes as the person watches.
  ///
  /// - Parameter event: What the row told.
  /// - Returns: The event that goes on; nil for none.
  static func answer(_ event: KeyRowEvent) -> KeyRowEvent? {
    switch event {
    case .press(.palette), .landed(.palette), .lift(.palette), .cancel(.palette), .activate(.palette):
      event
    case .lift(let key), .activate(let key):
      .watchingPress(key)
    case .press, .landed, .cancel, .slide, .moved, .commandsLaidOut, .command, .showCommands, .closeCommands,
      .favorite, .watchingPress:
      nil
    case .closeAllKeys, .middleStart, .laidOut, .nudged, .openSystemSettings, .pasteMacCopy, .takeControl:
      event
    }
  }
}
