/// A page of the introduction on the Mac, over the whole main window: the frame every page has, its middle, and the
/// code sheet over it.
public struct MacIntroductionState: Equatable, Sendable {
  /// What stands in the page's middle.
  public enum Body: Equatable, Sendable {
    /// Nothing: the welcome.
    case nothing
    /// What this Mac is for: shared, or only for seeing others. `shares` says which is chosen, `share` and `see` are
    /// their words, and neither can be chosen while `isEnabled` is false.
    case uses(shares: Bool, isEnabled: Bool, share: IntroductionLine, see: IntroductionLine)
    /// The permissions macOS asks the person to turn on, beside a drawn Mac. `next` is the row whose button is the one
    /// to press, nil once every one is on; the drawn Mac has its pointer with `showsPointer`, and a clear screen with
    /// `showsScreen`.
    case permissions([PermissionRowState], next: String?, showsPointer: Bool, showsScreen: Bool)
    /// The person's other devices.
    case devices(MacDevicesState)
    /// A Mac being paired from the page. The frame has its title, its line and its buttons.
    case pairing(ViewerMessage)
  }

  /// What every page has.
  public var frame: IntroductionFrameState
  /// The page's middle.
  public var body: Body
  /// What went wrong, as sharing that couldn't start, with its way forward; it stands where the frame's note would.
  public var problem: WarningRowState?
  /// The sheet that shows a code to an iPhone or iPad, still drawn as it goes away; nil once it has gone.
  public var code: PairCodeState?
  /// Whether that sheet is up; false as it goes away.
  public var showsCode: Bool

  /// Creates the state.
  public init(
    frame: IntroductionFrameState,
    body: Body = .nothing,
    problem: WarningRowState? = nil,
    code: PairCodeState? = nil,
    showsCode: Bool = false
  ) {
    self.frame = frame
    self.body = body
    self.problem = problem
    self.code = code
    self.showsCode = showsCode
  }
}
