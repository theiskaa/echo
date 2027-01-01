/// This Mac's page: its name and icon, where it stands, the switch that shares it, and how a new device gets in.
public struct ThisMacPageState: Equatable, Sendable {
  /// Where this Mac stands, which the dot before the line under its name says in a colour.
  public enum Standing: Equatable, Sendable {
    /// Shared.
    case shared
    /// Not shared.
    case notShared
    /// Something is wrong, which the row under the switch says.
    case problem
  }

  /// This Mac's name, as other Macs see it.
  public var name: String
  /// The SF Symbol for its icon.
  public var symbol: String
  /// Where it stands.
  public var standing: Standing
  /// That in words, with how many devices can open it: "Sharing is on · 4 devices can open it".
  public var standingLine: String
  /// Who sees both, under the name.
  public var detail: String
  /// "Edit…", which opens the editor of both.
  public var edit: String
  /// What VoiceOver calls that: "Edit Name and Icon…".
  public var editLabel: String
  /// Its name and icon while they are being changed here, if they are.
  public var editor: MacEditorState?
  /// The switch that shares this Mac.
  public var share: SwitchRowState
  /// Why sharing couldn't start, under that switch; nil while nothing is wrong.
  public var shareProblem: WarningRowState?
  /// "New Devices", over how one gets in.
  public var newDevicesTitle: String
  /// The card that shows the code an iPhone or iPad scans to pair.
  public var pairCode: PairCodeRowState
  /// What a new device may do.
  public var newMacs: NewMacsRowState

  /// Creates the page.
  public init(
    name: String,
    symbol: String,
    standing: Standing,
    standingLine: String,
    detail: String,
    edit: String,
    editLabel: String,
    editor: MacEditorState?,
    share: SwitchRowState,
    shareProblem: WarningRowState?,
    newDevicesTitle: String,
    pairCode: PairCodeRowState,
    newMacs: NewMacsRowState
  ) {
    self.name = name
    self.symbol = symbol
    self.standing = standing
    self.standingLine = standingLine
    self.detail = detail
    self.edit = edit
    self.editLabel = editLabel
    self.editor = editor
    self.share = share
    self.shareProblem = shareProblem
    self.newDevicesTitle = newDevicesTitle
    self.pairCode = pairCode
    self.newMacs = newMacs
  }
}
