/// What Setup draws: one page, three groups, and a line that says what is left.
public struct SetupState: Equatable, Sendable {
  /// Its title.
  public var title: String
  /// What Echo is for.
  public var subtitle: String
  /// "This Mac".
  public var thisMacTitle: String
  /// The sharing switch.
  public var share: SwitchRowState
  /// Why sharing couldn't start, under its switch; nil while nothing is wrong.
  public var shareProblem: WarningRowState?
  /// The sharing row's symbol.
  public var shareSymbol: String
  /// The permissions, with where each stands.
  public var permissions: [PermissionRowState]
  /// Under This Mac: that it can be reached while locked, not while asleep.
  public var thisMacFootnote: String
  /// "Finding your Macs".
  public var findingTitle: String
  /// Tailscale, and the Macs it found.
  public var tailscale: FinderRowState
  /// The local network, and the Macs found on it.
  public var network: FinderRowState
  /// Where the screen goes.
  public var findingFootnote: String
  /// "New devices".
  public var newMacsTitle: String
  /// "You approve each device once".
  public var approveTitle: String
  /// Its symbol.
  public var approveSymbol: String
  /// That a new device asks once, then is remembered.
  public var approveDetail: String
  /// What a new device may do as the prompt starts: watch and control, or only watch.
  public var newMacs: NewMacsRowState
  /// "Unlocking is up to you".
  public var unlockTitle: String
  /// Its symbol.
  public var unlockSymbol: String
  /// That the prompt offers Unlock for a device that controls this Mac, off unless chosen, and what it means.
  public var unlockDetail: String
  /// The row that shows the code an iPhone or iPad scans to pair.
  public var pairCode: PairCodeRowState
  /// What is left, or that Echo is ready.
  public var status: String
  /// "Later" while something is left to do; nil once Setup is ready.
  public var later: String?
  /// "Done".
  public var done: String

  /// Creates the state.
  public init(
    title: String,
    subtitle: String,
    thisMacTitle: String,
    share: SwitchRowState,
    shareProblem: WarningRowState?,
    shareSymbol: String,
    permissions: [PermissionRowState],
    thisMacFootnote: String,
    findingTitle: String,
    tailscale: FinderRowState,
    network: FinderRowState,
    findingFootnote: String,
    newMacsTitle: String,
    approveTitle: String,
    approveSymbol: String,
    approveDetail: String,
    newMacs: NewMacsRowState,
    unlockTitle: String,
    unlockSymbol: String,
    unlockDetail: String,
    pairCode: PairCodeRowState,
    status: String,
    later: String?,
    done: String
  ) {
    self.title = title
    self.subtitle = subtitle
    self.thisMacTitle = thisMacTitle
    self.share = share
    self.shareProblem = shareProblem
    self.shareSymbol = shareSymbol
    self.permissions = permissions
    self.thisMacFootnote = thisMacFootnote
    self.findingTitle = findingTitle
    self.tailscale = tailscale
    self.network = network
    self.findingFootnote = findingFootnote
    self.newMacsTitle = newMacsTitle
    self.approveTitle = approveTitle
    self.approveSymbol = approveSymbol
    self.approveDetail = approveDetail
    self.newMacs = newMacs
    self.unlockTitle = unlockTitle
    self.unlockSymbol = unlockSymbol
    self.unlockDetail = unlockDetail
    self.pairCode = pairCode
    self.status = status
    self.later = later
    self.done = done
  }

  /// Whether everything Setup shows is done, so Done is enabled and there is no Later.
  public var isReady: Bool {
    later == nil
  }
}
