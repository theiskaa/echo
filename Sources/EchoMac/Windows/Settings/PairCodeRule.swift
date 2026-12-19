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

  /// What asking for the code does.
  enum Ask: Equatable {
    /// The sheet comes up.
    case open
    /// The sheet comes up once the one going away has ended, never before.
    case openOnceGone
    /// A sheet that stopped, or couldn't show a code, starts over.
    case again
    /// The sheet is up and stays as it is.
    case nothing
  }

  /// How long a code shows before a new one takes its place. A code is good for a minute, so at most two are at
  /// once, and none for more than half a minute after it left the screen.
  static let every = Duration.seconds(30)
  /// How many codes show before the sheet stops, five minutes of them, so a sheet left open on an empty desk doesn't
  /// keep a good code on screen for hours.
  static let most = 10

  /// What asking for the code does. From the panel or Sharing's row, a sheet already up is left as it is: only its
  /// own button starts it over, and only once it stopped or couldn't show a code, so asking again never makes a
  /// code beside the one showing.
  ///
  /// - Parameters:
  ///   - session: What the sheet keeps while it is up or going away; nil when there is none.
  ///   - fromSheet: Whether the sheet's own button asked.
  /// - Returns: What it does.
  static func ask(_ session: PairCodeSession?, fromSheet: Bool) -> Ask {
    guard let session else {
      return .open
    }
    guard session.isShown else {
      return .openOnceGone
    }
    return fromSheet && (session.stopped || session.trouble != nil) ? .again : .nothing
  }

  /// Whether a code may draw: only in the sheet whose own window was waited out of the picture this Mac shares.
  ///
  /// - Parameters:
  ///   - leftOut: The window that was left out, if one was.
  ///   - attached: The window of the sheet up now, if one is.
  /// - Returns: Whether they are the same window.
  static func mayDraw(leftOut: Int?, attached: Int?) -> Bool {
    leftOut != nil && leftOut == attached
  }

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
