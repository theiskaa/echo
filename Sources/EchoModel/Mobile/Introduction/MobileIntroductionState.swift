/// What the introduction draws on iOS, over the whole window: the page's frame, and its middle.
public struct MobileIntroductionState: Equatable, Sendable {
  /// What stands in a page's middle, under its title and line, which it never repeats.
  public enum Body: Equatable, Sendable {
    /// Nothing: the welcome.
    case nothing
    /// No Mac yet: a row that says Echo looks, where the first one will be, and once a look ended with none, what to
    /// do on the Mac.
    case looking(IntroductionLine, help: FindingHelpState?)
    /// The Macs found, each with its button, titled `pair`: the first and only one's answers Return where
    /// `takesReturn`. Under them, a question to someone whose own isn't there, and Look Again.
    case found([NearbyMacState], pair: String, takesReturn: Bool, notHere: String, look: LookAgainState)
    /// No Mac, and Echo can't look for one, as Local Network is off for it: why, and the way to turn it on.
    case off(FindingOffState)
    /// A Mac being paired: its code, the wait for Allow there, or how it ended.
    case pairing(ViewerMessage)
  }

  /// The mark, the title and its line, the buttons at the foot and the way back.
  public var frame: IntroductionFrameState
  /// What stands in the page's middle.
  public var body: Body

  /// Creates the page.
  public init(frame: IntroductionFrameState, body: Body = .nothing) {
    self.frame = frame
    self.body = body
  }
}
