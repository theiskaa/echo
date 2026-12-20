/// Macs in Settings on iOS: the paired Macs, each opening a page of its own with its name and icon, which the Mac's
/// editor changes, its address, how fingers point on it, and Forget, which asks first; Add a Mac as the list's last
/// row; and Files, where files sent or pasted go on every Mac.
public struct MobileMacsSettingsState: Equatable, Sendable {
  /// The paired Macs, each with its address; what the list says without any; and, under it, why the last Forget
  /// failed.
  public var list: MacListState
  /// "Add a Mac…", the list's last row.
  public var add: String
  /// "Edit…", on a Mac's page, which opens the editor of its name and icon.
  public var edit: String
  /// The editor of a Mac's name and icon, while one is changed on its page.
  public var editor: MacEditorState?
  /// "Address", on a Mac's page, before where it is reached.
  public var address: String
  /// Pointing's menu on each Mac's page, by the Mac's id: Default, which follows Settings › Touch, Trackpad or Touch.
  public var pointing: [String: MenuRowState]
  /// Under a Mac's Pointing: what Default follows.
  public var pointingFootnote: String
  /// "Forget This Mac", on a Mac's page.
  public var forgetMac: String
  /// "Forget", in the question it asks first.
  public var forget: String
  /// Files' menu, of where files sent or pasted go: placed where the person works, or saved in the Mac's Downloads, in
  /// Echo.
  public var sentFiles: MenuRowState
  /// Under Files: what it is for, and what it leaves alone.
  public var sentFilesFootnote: String

  /// Creates the page.
  public init(
    list: MacListState,
    add: String,
    edit: String,
    editor: MacEditorState?,
    address: String,
    pointing: [String: MenuRowState],
    pointingFootnote: String,
    forgetMac: String,
    forget: String,
    sentFiles: MenuRowState,
    sentFilesFootnote: String
  ) {
    self.list = list
    self.add = add
    self.edit = edit
    self.editor = editor
    self.address = address
    self.pointing = pointing
    self.pointingFootnote = pointingFootnote
    self.forgetMac = forgetMac
    self.forget = forget
    self.sentFiles = sentFiles
    self.sentFilesFootnote = sentFilesFootnote
  }

  /// A paired Mac, by its row's id.
  ///
  /// - Returns: The Mac, while it is paired.
  public func mac(_ id: String) -> RememberedMac? {
    list.macs.first { $0.id == id }
  }
}
