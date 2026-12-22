/// What Setup draws, on one page: what is left to do, then this Mac, then the person's other devices.
public struct SetupState: Equatable, Sendable {
  /// "Welcome to Echo".
  public var title: String
  /// How much is left, or that Echo is ready.
  public var line: String
  /// What is left, the one thing to do now first; empty once Echo is ready.
  public var steps: [SetupStepState]
  /// "This Mac".
  public var thisMacTitle: String
  /// The sharing switch.
  public var share: SwitchRowState
  /// Why sharing couldn't start, under its switch; nil while nothing is wrong.
  public var shareProblem: WarningRowState?
  /// The permissions that are on.
  public var allowed: [SetupRowState]
  /// "Your other devices".
  public var devicesTitle: String
  /// The Macs found, Tailscale while it needs the person, and pairing an iPhone or iPad; none without this Mac's key,
  /// which each needs.
  public var devices: [SetupRowState]
  /// Where the rest is chosen.
  public var more: String
  /// "Later" while something is left to do; nil once Echo is ready.
  public var later: String?
  /// "Done".
  public var done: String

  /// Creates the state.
  public init(
    title: String,
    line: String,
    steps: [SetupStepState],
    thisMacTitle: String,
    share: SwitchRowState,
    shareProblem: WarningRowState?,
    allowed: [SetupRowState],
    devicesTitle: String,
    devices: [SetupRowState],
    more: String,
    later: String?,
    done: String
  ) {
    self.title = title
    self.line = line
    self.steps = steps
    self.thisMacTitle = thisMacTitle
    self.share = share
    self.shareProblem = shareProblem
    self.allowed = allowed
    self.devicesTitle = devicesTitle
    self.devices = devices
    self.more = more
    self.later = later
    self.done = done
  }

  /// Whether nothing is left to do, so Done is the one thing to click.
  public var isReady: Bool {
    later == nil
  }
}
