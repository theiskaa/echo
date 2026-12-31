/// What the person does in Settings on iOS, a sheet over the window.
public enum SettingsSheetEvent: Equatable, Sendable {
  /// Closes Settings.
  case close
  /// Opens a page of Settings, or goes back: the pages open over the first, as they stand now.
  case path([MobileSettingsPage])
  /// Starts changing this device's name where it stands on the first page, as its field takes the keyboard.
  case deviceName
  /// What the views it shares with the Mac's Settings send: the control shortcut's card, and Save Energy's switch.
  case settings(SettingsEvent)
  /// Whether ⌥Tab and ⌥Space go to the Mac as ⌘Tab and ⌘Space while controlling.
  case remaps(Bool)
  /// When the keys row shows: the choice of Show Keys' menu, by its place.
  case showKeys(Int)
  /// Whether Echo plays haptics.
  case haptics(Bool)
  /// Whether the picture zooms in on where the person types as Echo's keyboard comes up: Zoom to Type's switch.
  case zoomToType(Bool)
  /// Whether Live and Line show over Echo's keyboard: Line Typing's switch.
  case lineTyping(Bool)
  /// How large the words show as the person talks to type: the step of Text Size's slider.
  case talkSize(Int)
  /// The language the person talks: the choice of Language's menu, by its place.
  case talkLanguage(Int)
  /// What the person does in Customize Keys, and where the keys stand.
  case keyEditor(KeyRowEditorEvent, KeysPlace)
  /// What the person does in the form for a shortcut of their own.
  case shortcutEditor(ShortcutEditorEvent)
  /// Whether ⌘. goes to the Mac as Esc.
  case periodEscapes(Bool)
  /// The key that, held, makes a trackpad's two-finger swipe the Mac's: the choice of Trackpad Swipes' menu, by its
  /// place.
  case swipeKey(Int)
  /// How fingers point on a Mac the person picked no way for: the choice of Touch, by its place.
  case pointing(Int)
  /// Opens the page of the Mac with that row, from Touch, where it has its own way of pointing: Settings closes.
  case mac(String)
  /// How fingers point on the one Mac with that choice id, by the place of its menu's choice.
  case macPointing(String, Int)
  /// How fast Trackpad mode's pointer goes: the step of the slider.
  case trackingSpeed(Int)
  /// Whether the pad's corner stands on its left: Left Hand's switch in Touch.
  case leftHanded(Bool)
  /// When a drag on the pad drops: Dragging's choice in Touch, by its place.
  case dragging(Int)
  /// Where files sent or pasted go on every Mac: Files' choice on the first page, by its place.
  case sentFiles(Int)
  /// What the person chose for full screen, or its note asked for again.
  case fullScreen(FullScreenEvent)
  /// Asks for the trackpad's lesson again, from Touch: it plays the next time the room is a trackpad.
  case showLesson
}
