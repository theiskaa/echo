/// Full Screen in Settings on iOS: the keys at the two sides, which side has the tools, where the handle that brings
/// both stands and when they go away; how the picture moves, and whether a Mac opens in full screen; and help, how it
/// works said again.
public struct MobileFullScreenSettingsState: Equatable, Sendable {
  /// "At the sides", over the keys there.
  public var sidesTitle: String
  /// "Customize Keys", the row that opens it.
  public var customize: String
  /// Customize Keys for full screen's two sides.
  public var editor: KeyRowEditorState
  /// Actions and tools: which side has them.
  public var tools: MenuRowState
  /// Handle: where it stands, if anywhere.
  public var handle: MenuRowState
  /// Hide the sides: when what came in goes.
  public var goes: MenuRowState
  /// Under the group: how the sides come in.
  public var sidesFootnote: String
  /// "Picture", over how it moves.
  public var pictureTitle: String
  /// Move the picture: what moves it to the rest of the Mac's screen.
  public var moves: MenuRowState
  /// Open Devices in Full Screen.
  public var opensFull: SwitchRowState
  /// Under the group: how the rest of the Mac's screen comes.
  public var pictureFootnote: String
  /// "Help", over the last group.
  public var helpTitle: String
  /// "Show How It Works Again", the row that asks for the first time's note again.
  public var teachAgain: String
  /// Under it: when the note shows.
  public var teachFootnote: String

  /// Creates the page.
  public init(
    sidesTitle: String,
    customize: String,
    editor: KeyRowEditorState,
    tools: MenuRowState,
    handle: MenuRowState,
    goes: MenuRowState,
    sidesFootnote: String,
    pictureTitle: String,
    moves: MenuRowState,
    opensFull: SwitchRowState,
    pictureFootnote: String,
    helpTitle: String,
    teachAgain: String,
    teachFootnote: String
  ) {
    self.sidesTitle = sidesTitle
    self.customize = customize
    self.editor = editor
    self.tools = tools
    self.handle = handle
    self.goes = goes
    self.sidesFootnote = sidesFootnote
    self.pictureTitle = pictureTitle
    self.moves = moves
    self.opensFull = opensFull
    self.pictureFootnote = pictureFootnote
    self.helpTitle = helpTitle
    self.teachAgain = teachAgain
    self.teachFootnote = teachFootnote
  }
}
