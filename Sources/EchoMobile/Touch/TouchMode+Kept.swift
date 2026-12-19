/// How Settings' Pointing is kept in the defaults: Trackpad, Touch, or Automatically, each by its name.
nonisolated extension TouchMode {
  // What Pointing keeps for Automatically, which leaves the way to the picture's room.
  private static let automatically = "automatically"

  /// The way Pointing in Settings says, as kept: Trackpad while nothing is, as before the person chooses, and for a
  /// value this version doesn't know. Touch and Trackpad kept before Automatically had a name of its own stay as they
  /// were.
  ///
  /// - Parameter kept: What the defaults hold, if anything.
  /// - Returns: The way; nil for Automatically.
  static func preferred(kept: String?) -> TouchMode? {
    if kept == automatically {
      return nil
    }
    return kept.flatMap(TouchMode.init(rawValue:)) ?? .trackpad
  }

  /// What the defaults keep for a way Pointing in Settings says.
  ///
  /// - Parameter preferred: The way; nil for Automatically.
  /// - Returns: Its name.
  static func kept(_ preferred: TouchMode?) -> String {
    preferred?.rawValue ?? automatically
  }
}
