/// The question the code's sheet turns into once a device scanned the code: whether to allow it, with no code to
/// compare.
public struct PairAllowState: Equatable, Sendable {
  /// The SF Symbol of the device that scanned: an iPhone or an iPad.
  public var symbol: String
  /// "Allow Maya's iPhone?".
  public var title: String
  /// That it scanned the code, and when to allow it.
  public var message: String
  /// The time left to answer.
  public var countdown: String
  /// Whether the time is nearly up.
  public var urgent: Bool
  /// "Let it unlock this Mac", offered only to a device that may control this Mac; nil for one that will only watch.
  public var unlock: String?
  /// What unlocking means: it types this Mac's password at its lock screen, and Echo never keeps it.
  public var unlockDetail: String
  /// Whether "Let it unlock this Mac" is on.
  public var unlocks: Bool
  /// "Don't Allow".
  public var deny: String
  /// "Allow".
  public var allow: String

  /// Creates the question.
  public init(
    symbol: String,
    title: String,
    message: String,
    countdown: String,
    urgent: Bool,
    unlock: String? = nil,
    unlockDetail: String = "",
    unlocks: Bool = false,
    deny: String,
    allow: String
  ) {
    self.symbol = symbol
    self.title = title
    self.message = message
    self.countdown = countdown
    self.urgent = urgent
    self.unlock = unlock
    self.unlockDetail = unlockDetail
    self.unlocks = unlocks
    self.deny = deny
    self.allow = allow
  }
}
