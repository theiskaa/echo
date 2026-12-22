import EchoFront
import EchoUI

/// What Settings keeps of its own on iOS: whether it is open, the pages open over its first page, why the last Forget
/// failed, this device's name while the person changes it on the first page, a paired Mac's name and icon while the
/// person changes them, on the Mac's page in Settings or from its row in the sidebar or its page beside it, and a
/// shortcut of the person's own while its form is open. Pure.
nonisolated struct MobileSettingsSession: Equatable {
  /// Whether Settings is open.
  private(set) var isOpen = false
  /// The pages open over Settings' first page, in the order they opened.
  private(set) var path: [MobileSettingsPage] = []
  /// Why the last Forget failed, shown under the paired Macs until Settings closes.
  private(set) var forgetFailed: String?
  /// This device's name, or a Mac's name and icon, while they are changed; every place the device or the Mac shows
  /// follows the draft until it is saved or put back.
  private(set) var editing: MacEdit?
  /// A shortcut of the person's own as its form stands, while the form is open.
  private(set) var shortcut: ShortcutDraft?

  /// The pages Customize Keys opens at, from the list of every key or the menus.
  static let customizeKeys: [MobileSettingsPage] = [.section(.keyboard), .customizeKeys]

  /// Whether the control shortcut's page is in front, where the shortcut is recorded.
  var showsControlShortcut: Bool {
    isOpen && path.last == .controlShortcut
  }

  /// Opens Settings, on its first page. A name being changed from the Mac's row or page under it is kept as it shows,
  /// as anything else done in the Mac's window keeps it.
  ///
  /// - Returns: The draft to keep, if one was open.
  mutating func open() -> MacEdit? {
    isOpen = true
    return answer(.save)
  }

  /// Closes Settings. It opens on its first page next time, with no failure shown, and a name being changed is kept
  /// as it shows.
  ///
  /// - Returns: The draft to keep, if one was open.
  mutating func close() -> MacEdit? {
    let kept = answer(.save)
    self = MobileSettingsSession()
    return kept
  }

  /// Opens a page of Settings, or goes back.
  ///
  /// - Parameter pages: The pages open over the first, as they stand now.
  mutating func show(_ pages: [MobileSettingsPage]) {
    path = pages
    if !pages.contains(.shortcut) {
      shortcut = nil
    }
  }

  /// Opens the form for a shortcut of the person's own over Customize Keys.
  ///
  /// - Parameter draft: The shortcut as it starts.
  mutating func openShortcut(_ draft: ShortcutDraft) {
    shortcut = draft
    path = Self.customizeKeys + [.shortcut]
  }

  /// The form's shortcut as it changed.
  ///
  /// - Parameter draft: The shortcut now.
  mutating func change(_ draft: ShortcutDraft) {
    shortcut = draft
  }

  /// Closes the form for a shortcut, back on Customize Keys.
  mutating func closeShortcut() {
    show(path.filter { $0 != .shortcut })
  }

  /// Starts changing a Mac's name and icon, keeping any other change still open.
  ///
  /// - Parameter edit: The new draft.
  /// - Returns: The draft that was open, to keep.
  mutating func edit(_ edit: MacEdit) -> MacEdit? {
    let kept = answer(.save)
    editing = edit
    return kept
  }

  /// Whether this device's name is being changed, where it stands on the first page.
  var namesThisDevice: Bool {
    editing?.mac == .thisDevice
  }

  /// Ends a change of this device's name and keeps it as it shows, as the first page going out of sight does; a Mac's
  /// name being changed stays open.
  ///
  /// - Returns: The draft to keep, if this device's name was being changed.
  mutating func keepDeviceName() -> MacEdit? {
    namesThisDevice ? answer(.save) : nil
  }

  /// Takes in what the person did in the editor.
  ///
  /// - Parameter event: What they did.
  /// - Returns: The draft to keep, on Save.
  mutating func answer(_ event: MacEditorEvent) -> MacEdit? {
    MacEdit.answer(event, to: &editing)
  }

  /// Forget was asked for a paired Mac: its page goes, so Macs shows as it is forgotten.
  ///
  /// - Parameter id: The Mac's id in Settings' list.
  mutating func forgetting(_ id: String) {
    path.removeAll { $0 == .mac(id) }
  }

  /// A paired Mac was forgotten: no failure shows any more, and a change to its name goes with it.
  ///
  /// - Parameter id: The Mac's id in Settings' list.
  mutating func forgot(_ id: String) {
    forgetFailed = nil
    if editing?.mac == .other(id: id) {
      editing = nil
    }
  }

  /// A paired Mac couldn't be forgotten: Settings shows why under the paired Macs. Closed, as when Forget came from the
  /// Mac's row in the sidebar, it opens on Macs.
  ///
  /// - Parameter why: Why it failed, as a sentence.
  mutating func couldNotForget(_ why: String) {
    forgetFailed = why
    if !isOpen {
      isOpen = true
      path = [.section(.macs)]
    }
  }
}
