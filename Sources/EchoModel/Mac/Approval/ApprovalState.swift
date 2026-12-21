/// The prompt on the shared Mac when an unknown Mac asks to use it, or, for a moment after nobody answered in time,
/// saying so.
public struct ApprovalState: Equatable, Sendable {
  /// "Studio wants to use this Mac", or "No answer in time".
  public var title: String
  /// Why to allow it only when expected, or that the Mac wasn't let in.
  public var message: String
  /// "Check that Studio shows the same code".
  public var codeLabel: String
  /// The code both Macs show, in two groups: "471 905".
  public var code: String
  /// "Let it control this Mac".
  public var control: SwitchRowState
  /// "Remember Studio", or this iPhone or iPad.
  public var remember: SwitchRowState
  /// "Let it hear this Mac", which can be turned on only while it will be remembered.
  public var hear: SwitchRowState
  /// "Let it unlock this Mac", which can be turned on only while it will be remembered and may control this Mac.
  public var unlock: SwitchRowState
  /// Why a choice can't be turned on, under them, while one can't; nil while every one can.
  public var choicesNote: String?
  /// "Don't Allow".
  public var deny: String
  /// "Allow".
  public var allow: String
  /// "Closes in 0:52 if you don't answer."
  public var countdown: String
  /// Whether the countdown is in its last seconds, drawn in orange.
  public var urgent: Bool
  /// Whether nobody answered in time: the title and message alone, with no code, choices or buttons, taking no
  /// clicks.
  public var ranOut: Bool

  /// Creates the state.
  public init(
    title: String,
    message: String,
    codeLabel: String,
    code: String,
    control: SwitchRowState,
    remember: SwitchRowState,
    hear: SwitchRowState,
    unlock: SwitchRowState,
    choicesNote: String? = nil,
    deny: String,
    allow: String,
    countdown: String,
    urgent: Bool = false,
    ranOut: Bool = false
  ) {
    self.title = title
    self.message = message
    self.codeLabel = codeLabel
    self.code = code
    self.control = control
    self.remember = remember
    self.hear = hear
    self.unlock = unlock
    self.choicesNote = choicesNote
    self.deny = deny
    self.allow = allow
    self.countdown = countdown
    self.urgent = urgent
    self.ranOut = ranOut
  }
}
