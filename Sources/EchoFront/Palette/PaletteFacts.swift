import EchoModel

/// What the command palette is drawn from: the device it is on, the open visit, the window's own items, the keys, the
/// actions run lately, what was typed and the row the person chose.
package struct PaletteFacts: Equatable {
  /// The device it is on. A Mac lists no Files, as it drags files and copies by itself, no Gestures, a touch screen's,
  /// and no way to another Mac, which its sidebar lists.
  package var here: Here
  /// The open visit; nil at home, or once it ended.
  package var visit: PaletteVisit?
  /// What the window adds to the View menu: Show Keys or Hide Keys, Customize Keys, the keyboard's item and the way to
  /// point; nil with no visit.
  package var items: WindowItemsState?
  /// Whether the person may talk to type now, while controlling on an iPad or an iPhone.
  package var talks: Bool
  /// Whether a look for the Macs is under way; nil where none can begin, as this device's key couldn't be read.
  package var looking: Bool?
  /// Whether the way to add a Mac would change anything: not on a Mac with its pair page, or the question before it,
  /// in front already.
  package var addsMac: Bool
  /// The control shortcut, Take Control's key.
  package var shortcut: ControlShortcut
  /// Whether Echo's own items show their keys: not while the keys go to the Mac.
  package var showsKeys: Bool
  /// The actions run lately from the palette on this device, latest first.
  package var recents: [PaletteAction] = []
  /// The names of the apps opened lately from this device on the Mac visited, latest first.
  package var openedApps: [String] = []
  /// What the person typed.
  package var query = ""
  /// The row the person chose with the arrows, or that was lit, if it still shows and runs.
  package var chosen: PaletteAction?
  /// Whether the search field takes the keys as it opens.
  package var typing = false
  /// Whether a hardware keyboard is attached, which the keyboard's hints are for.
  package var hardwareKeyboard = false

  /// Creates the facts.
  package init(
    here: Here,
    visit: PaletteVisit?,
    items: WindowItemsState?,
    talks: Bool = false,
    looking: Bool? = false,
    addsMac: Bool = true,
    shortcut: ControlShortcut,
    showsKeys: Bool,
    recents: [PaletteAction] = [],
    openedApps: [String] = [],
    query: String = "",
    chosen: PaletteAction? = nil,
    typing: Bool = false,
    hardwareKeyboard: Bool = false
  ) {
    self.here = here
    self.visit = visit
    self.items = items
    self.talks = talks
    self.looking = looking
    self.addsMac = addsMac
    self.shortcut = shortcut
    self.showsKeys = showsKeys
    self.recents = recents
    self.openedApps = openedApps
    self.query = query
    self.chosen = chosen
    self.typing = typing
    self.hardwareKeyboard = hardwareKeyboard
  }
}
