/// General: Echo's version, whether it checks for updates by itself, and whether it opens at login.
public struct GeneralPageState: Equatable, Sendable {
  /// "Echo 0.4.0".
  public var version: String
  /// That Echo has no account and no servers, under it.
  public var note: String
  /// "Check Now", which checks for an update; nil in a build that can't update itself.
  public var check: String?
  /// The switch for checking for updates by itself; nil in a build that can't update itself.
  public var checksForUpdates: SwitchRowState?
  /// When Echo checks, and when it installs what was downloaded, under that switch; nil without it.
  public var updatesNote: String?
  /// "Startup", over Open at login.
  public var startupTitle: String
  /// The switch that opens Echo at login.
  public var openAtLogin: SwitchRowState
  /// Why Open at login didn't change, under its switch; nil while nothing is wrong.
  public var openAtLoginProblem: WarningRowState?

  /// Creates the page.
  public init(
    version: String,
    note: String,
    check: String?,
    checksForUpdates: SwitchRowState?,
    updatesNote: String?,
    startupTitle: String,
    openAtLogin: SwitchRowState,
    openAtLoginProblem: WarningRowState?
  ) {
    self.version = version
    self.note = note
    self.check = check
    self.checksForUpdates = checksForUpdates
    self.updatesNote = updatesNote
    self.startupTitle = startupTitle
    self.openAtLogin = openAtLogin
    self.openAtLoginProblem = openAtLoginProblem
  }
}
