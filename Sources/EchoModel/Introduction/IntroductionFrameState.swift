/// What every page of the introduction has under Echo's mark, whatever is in its middle: the title and the line under
/// it, a small note, the buttons at its foot, the way back, and which step it is.
public struct IntroductionFrameState: Equatable, Sendable {
  /// Which page it is, so a change of it slides and any other change only fades.
  public var step: IntroductionStep
  /// How far along its front end's pages it is, 0 for the welcome: one further on comes in from the other side.
  public var place: Int
  /// Whether Echo is connecting to the device being paired, so its mark sends out rings.
  public var isBusy: Bool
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
    place: Int = 0,
    isBusy: Bool = false,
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
    self.place = place
    self.isBusy = isBusy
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
