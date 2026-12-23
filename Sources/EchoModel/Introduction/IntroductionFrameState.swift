/// What every page of the introduction has, whatever is in its middle: Echo's mark, the title and the line under it,
/// a small note, the buttons at its foot, the way back, and which step it is.
public struct IntroductionFrameState: Equatable, Sendable {
  /// Where Echo's mark stands. It moves there from where it was.
  public enum Mark: Equatable, Sendable {
    /// Large, over the welcome.
    case welcome
    /// Small, over a page's title.
    case small
    /// Not on the page.
    case hidden
  }

  /// Which page it is, so a change of it slides and any other change only fades.
  public var step: IntroductionStep
  /// Where the mark stands.
  public var mark: Mark
  /// The page's title, whatever state the page is in.
  public var title: String
  /// The line under the title.
  public var line: String
  /// The small line under the page's middle; nil for none.
  public var note: String?
  /// The capsule at the foot; nil for none.
  public var main: IntroductionButton?
  /// The words under it that are a button too; nil for none.
  public var quiet: IntroductionButton?
  /// The round button at the leading corner, its title what VoiceOver calls it; nil hides it.
  public var back: IntroductionButton?
  /// What Esc sends; nil when Esc does nothing.
  public var escape: MainEvent?
  /// Which step it is, of how many; nil for a page that is none.
  public var steps: IntroductionSteps?

  /// Creates the frame.
  public init(
    step: IntroductionStep,
    mark: Mark,
    title: String,
    line: String,
    note: String? = nil,
    main: IntroductionButton? = nil,
    quiet: IntroductionButton? = nil,
    back: IntroductionButton? = nil,
    escape: MainEvent? = nil,
    steps: IntroductionSteps? = nil
  ) {
    self.step = step
    self.mark = mark
    self.title = title
    self.line = line
    self.note = note
    self.main = main
    self.quiet = quiet
    self.back = back
    self.escape = escape
    self.steps = steps
  }
}
