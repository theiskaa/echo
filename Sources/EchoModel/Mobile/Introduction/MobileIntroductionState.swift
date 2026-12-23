import Foundation

/// What the introduction draws on iOS, over the whole window: the page's frame, and its middle.
public struct MobileIntroductionState: Equatable, Sendable {
  /// What stands in a page's middle, under its title and line, which it never repeats.
  public enum Body: Equatable, Sendable {
    /// Nothing but the mark, if the frame has it: the welcome, and finding a Mac until one is found or a look ends.
    case nothing
    /// What to do on the Mac first, a step each, under a drawing of Echo's menu there, and where to get Echo for it.
    case onMac(steps: [AttributedString], menu: DrawnMenuState, get: String)
    /// The Macs found, each with its button, titled `pair`: the first and only one's answers Return where
    /// `takesReturn`. Under them, what to do where the person's own isn't there, and Look Again.
    case found([NearbyMacState], pair: String, takesReturn: Bool, notHere: String, look: LookAgainState)
    /// No Mac yet: what to do on the Mac, a step each, while Echo keeps looking.
    case noneYet(steps: [AttributedString])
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
