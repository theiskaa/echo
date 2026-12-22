/// The question whether a device may use this Mac, asked the same way in both places it is: on the prompt, with a code
/// to compare, and on the sheet whose code the device scanned. For a moment after nobody answered the prompt in time,
/// it says so instead.
public struct ApprovalState: Equatable, Sendable {
  /// A code both Macs show, to compare.
  public struct Code: Equatable, Sendable {
    /// "Check that Studio shows the same code".
    public var label: String
    /// Its digits, in two groups: "471 905".
    public var digits: String

    /// Creates the code.
    public init(label: String, digits: String) {
      self.label = label
      self.digits = digits
    }
  }

  /// The SF Symbol of the device asking.
  public var symbol: String
  /// "Allow Studio?", or "No answer in time".
  public var title: String
  /// Why it asks and when to allow it, or that it wasn't let in.
  public var message: String
  /// The code to compare; nil for a device that scanned this Mac's code.
  public var code: Code?
  /// "Let it control this Mac"; nil for a device that scanned, which may what new Macs may.
  public var control: SwitchRowState?
  /// "Remember it"; nil for a device that scanned, which always is.
  public var remember: SwitchRowState?
  /// "Let it hear this Mac", which can be turned on only while it will be remembered.
  public var hear: SwitchRowState
  /// "Let it unlock this Mac", which can be turned on only while it will be remembered and may control this Mac; nil
  /// for a device that scanned and will only watch.
  public var unlock: SwitchRowState?
  /// Under the choices: where they are changed later, or why one can't be turned on.
  public var note: String
  /// "Don't Allow".
  public var deny: String
  /// "Allow".
  public var allow: String
  /// "Closes in 0:52".
  public var countdown: String
  /// Whether the countdown is in its last seconds, drawn in orange.
  public var urgent: Bool
  /// Whether nobody answered in time: the device, the title and the message alone, with no code, choices or buttons,
  /// taking no clicks.
  public var ranOut: Bool

  /// Creates the question.
  public init(
    symbol: String,
    title: String,
    message: String,
    code: Code? = nil,
    control: SwitchRowState? = nil,
    remember: SwitchRowState? = nil,
    hear: SwitchRowState,
    unlock: SwitchRowState?,
    note: String,
    deny: String,
    allow: String,
    countdown: String,
    urgent: Bool = false,
    ranOut: Bool = false
  ) {
    self.symbol = symbol
    self.title = title
    self.message = message
    self.code = code
    self.control = control
    self.remember = remember
    self.hear = hear
    self.unlock = unlock
    self.note = note
    self.deny = deny
    self.allow = allow
    self.countdown = countdown
    self.urgent = urgent
    self.ranOut = ranOut
  }
}
