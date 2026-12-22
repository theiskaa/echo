/// What the person does in Settings on iOS, a sheet over the window.
public enum SettingsSheetEvent: Equatable, Sendable {
  /// Closes Settings.
  case close
  /// Opens a page of Settings, or goes back: the pages open over the first, as they stand now.
  case path([MobileSettingsPage])
  /// Closes Settings and shows the page for adding a Mac, from Macs.
  case addMac
  /// Opens the editor of a paired Mac's name and icon, from its page, by its row's id.
  case editMac(String)
  /// Starts changing this device's name where it stands on the first page, as its field takes the keyboard.
  case deviceName
  /// What the views it shares with the Mac's Settings send: Forget on a Mac it opens, once the person said so twice,
  /// and the control shortcut's card.
  case settings(SettingsEvent)
  /// Whether ⌥Tab and ⌥Space go to the Mac as ⌘Tab and ⌘Space while controlling.
  case remaps(Bool)
  /// When the keys row shows: the choice of Show Keys' menu, by its place.
  case showKeys(Int)
  /// Whether the keys row's keys play haptics.
  case haptics(Bool)
  /// Whether the picture zooms in on where the person types as Echo's keyboard comes up: Zoom to Type's switch.
  case zoomToType(Bool)
  /// Whether Live and Line show over Echo's keyboard: Line Typing's switch.
  case lineTyping(Bool)
  /// What the person does in Customize Keys.
  case keyEditor(KeyRowEditorEvent)
  /// What the person does in the form for a shortcut of their own.
  case shortcutEditor(ShortcutEditorEvent)
  /// Whether ⌘. goes to the Mac as Esc.
  case periodEscapes(Bool)
  /// The key that, held, makes a trackpad's two-finger swipe the Mac's: the choice of Trackpad Swipes' menu, by its
  /// place.
  case swipeKey(Int)
  /// How fingers point on a Mac the person picked no way for: the choice of Touch, by its place.
  case pointing(Int)
  /// How fingers point on one paired Mac: the choice of Pointing's menu on the Mac's page, by the Mac's id there and
  /// the choice's place.
  case macPointing(String, Int)
  /// How fast Trackpad mode's pointer goes: the step of the slider.
  case trackingSpeed(Int)
  /// Whether the pad's corner stands on its left: Left Hand's switch in Touch.
  case leftHanded(Bool)
  /// When a drag on the pad drops: Dragging's choice in Touch, by its place.
  case dragging(Int)
  /// Where files sent or pasted go on every Mac: Files' choice in Macs, by its place.
  case sentFiles(Int)
  /// Asks for the trackpad's lesson again, from Touch: it plays the next time the room is a trackpad.
  case showLesson
}
