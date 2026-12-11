/// When the sheet that pairs an iPhone or iPad shows a code: only once the sheet is out of the picture this Mac
/// shares, only while this Mac is shared, a new one every 30 seconds, none while a device that scanned one waits for
/// Allow, and no more once five minutes of them went unscanned.
enum PairCodeRule {
  /// What the sheet does next.
  enum Step: Equatable {
    /// What shows stays.
    case keep
    /// A new code is asked for, and takes the place of the one showing.
    case show
    /// The code showing goes, and none takes its place for now.
    case hide
    /// The code showing goes, and the sheet stops until the person asks for a code again.
    case stop
  }

  /// How long a code shows before a new one takes its place. A code is good for a minute, so at most two are at
  /// once, and none for more than half a minute after it left the screen.
  static let every = Duration.seconds(30)
  /// How many codes show before the sheet stops, five minutes of them, so a sheet left open on an empty desk doesn't
  /// keep a good code on screen for hours.
  static let most = 10

  /// What the sheet does next.
  ///
  /// - Parameters:
  ///   - leftOut: Whether the sheet's window is out of the picture this Mac shares.
  ///   - sharing: Whether this Mac is shared.
  ///   - asking: Whether a device that scanned a code waits for Allow.
  ///   - stopped: Whether the sheet stopped showing codes.
  ///   - shown: How many codes showed since the sheet opened, or since the person asked again.
  ///   - due: Whether no code shows, or the one showing has been up its time.
  /// - Returns: The step.
  static func next(leftOut: Bool, sharing: Bool, asking: Bool, stopped: Bool, shown: Int, due: Bool) -> Step {
    guard leftOut, sharing, !asking else {
      return .hide
    }
    guard !stopped, due else {
      return .keep
    }
    return shown < most ? .show : .stop
  }
}
