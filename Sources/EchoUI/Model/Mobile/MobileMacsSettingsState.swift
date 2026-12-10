/// Macs in Settings on iOS: the paired Macs, each opening a page of its own with its name and icon, which the Mac's
/// editor changes, its address, how fingers point on it, and Forget, which asks first; and Add a Mac at their foot.
public struct MobileMacsSettingsState: Equatable, Sendable {
  /// The paired Macs, each with its address; what the list says without any; and, under it, why the last Forget
  /// failed.
  public var list: MacListState
  /// "Add a Mac…", under them.
  public var add: String
  /// "Edit…", on a Mac's page, which opens the editor of its name and icon.
  public var edit: String
  /// The editor of a Mac's name and icon, while one is changed on its page.
  public var editor: MacEditorState?
  /// "Address", on a Mac's page, before where it is reached.
  public var address: String
  /// Pointing's menu on each Mac's page, by the Mac's id: Default, which follows Settings › Touch, Touch or Trackpad.
  public var pointing: [String: MenuRowState]
  /// Under a Mac's Pointing: what Default follows.
  public var pointingFootnote: String
  /// "Forget This Mac", on a Mac's page.
  public var forgetMac: String
  /// "Forget", in the question it asks first.
  public var forget: String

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
    forget: String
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
  }

  /// A paired Mac, by its row's id.
  ///
  /// - Parameter id: The id.
  /// - Returns: The Mac, while it is paired.
  public func mac(_ id: String) -> RememberedMac? {
    list.macs.first { $0.id == id }
  }
}
