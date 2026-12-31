/// Full Screen in Settings on iOS: what a finger slid in from each side brings; the keys that come in and when they go
/// away; how the picture moves, and whether a Mac opens in full screen; and help, how it works said again.
public struct MobileFullScreenSettingsState: Equatable, Sendable {
  /// "Slide in from", over what each side brings.
  public var sidesTitle: String
  /// The right: what a finger slid in from there brings.
  public var right: MenuRowState
  /// The left, the same.
  public var left: MenuRowState
  /// Show Handles: whether one stands at each side.
  public var handles: SwitchRowState
  /// Under the group: whose the top and bottom edges are.
  public var sidesFootnote: String
  /// "What comes in", over the keys and when they go.
  public var comesTitle: String
  /// "Customize Keys", the row that opens it.
  public var customize: String
  /// Goes away: when what came in does.
  public var goes: MenuRowState
  /// "Picture", over how it moves.
  public var pictureTitle: String
  /// Moves: what moves the picture to the rest of the Mac's screen.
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
    right: MenuRowState,
    left: MenuRowState,
    handles: SwitchRowState,
    sidesFootnote: String,
    comesTitle: String,
    customize: String,
    goes: MenuRowState,
    pictureTitle: String,
    moves: MenuRowState,
    opensFull: SwitchRowState,
    pictureFootnote: String,
    helpTitle: String,
    teachAgain: String,
    teachFootnote: String
  ) {
    self.sidesTitle = sidesTitle
    self.right = right
    self.left = left
    self.handles = handles
    self.sidesFootnote = sidesFootnote
    self.comesTitle = comesTitle
    self.customize = customize
    self.goes = goes
    self.pictureTitle = pictureTitle
    self.moves = moves
    self.opensFull = opensFull
    self.pictureFootnote = pictureFootnote
    self.helpTitle = helpTitle
    self.teachAgain = teachAgain
    self.teachFootnote = teachFootnote
  }
}
