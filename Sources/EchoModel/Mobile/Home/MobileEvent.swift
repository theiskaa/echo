import CoreGraphics
import Foundation

/// What the person does in the window on iOS.
public enum MobileEvent: Equatable, Sendable {
  /// What the views it shares with the Mac's window send: choosing a row, Open, Pair, Look Again, and what a visit's
  /// bar and messages send.
  case main(MainEvent)
  /// Opens a Mac, by its row's id, and takes control as its picture first shows; also one being opened already.
  case openControlling(String)
  /// Opens a Mac, by its row's id, and only watches it, though Start in Control is on; also one being opened already.
  case openWatching(String)
  /// Shows the visit under way again where it was left, from the home's card of the Mac open here.
  case showVisit
  /// Whether the home's card of the Mac open here is in sight, told as it comes on screen and as it goes.
  case cardInSight(Bool)
  /// Whether the page is in sight, told as it comes on screen and once it went, as after it slid away from the list.
  case pageInSight(Bool)
  /// Where Settings or another sheet stands in the window, told once it is up; nil as soon as it starts to go.
  case sheetStands(CGRect?)
  /// Whether the window is one column wide, told as it first shows and as that changes.
  case oneColumn(Bool)
  /// Goes back from the page to the list of Macs, while the window is one column wide.
  case goBack
  /// Shows the list of Macs or puts it away with the system's sidebar button, while the window has room for the list
  /// and the page. The system sends it too, as it lays the two out by itself.
  case columns(MobileColumns)
  /// Opens Settings, from the home's gear.
  case openSettings
  /// Closes Settings.
  case closeSettings
  /// Opens a page of Settings, or goes back: the pages open over the first, as they stand now.
  case settingsPath([MobileSettingsPage])
  /// Starts changing this device's name where it stands on Settings' first page, as its field takes the keyboard, or
  /// from this device's name on the page for adding a Mac, which opens Settings first.
  case deviceName
  /// Types this device's name, as the Macs will see it.
  case name(String)
  /// What the views it shares with the Mac's Settings send: Forget on a Mac it opens, once the person said so twice,
  /// and the control shortcut's card.
  case settings(SettingsEvent)
  /// Opens Echo's page in the system's Settings, where Local Network is turned on.
  case openSystemSettings
  /// Types a Mac's Tailscale name or address, on the page for adding a Mac.
  case typed(String)
  /// Pairs with the Mac at the name or address typed.
  case pairTyped
  /// What the person does to scan a Mac's code, and what the camera reads.
  case scan(ScanEvent)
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
  /// Opens Customize Keys, from a menu.
  case customizeKeys
  /// What the person does in Customize Keys, and where the keys stand.
  case keyEditor(KeyRowEditorEvent, KeysPlace)
  /// How large the words show as the person talks to type: the step of Settings' slider.
  case talkSize(Int)
  /// The language the person talks: the choice of Settings › Keyboard, by its place.
  case talkLanguage(Int)
  /// What the person does in the form for a shortcut of their own.
  case shortcutEditor(ShortcutEditorEvent)
  /// Whether ⌘. goes to the Mac as Esc.
  case periodEscapes(Bool)
  /// The key that, held, makes a trackpad's two-finger swipe the Mac's: the choice of Trackpad Swipes' menu, by its
  /// place.
  case swipeKey(Int)
  /// How fingers point on a Mac the person picked no way for: the choice of Settings › Touch, by its place.
  case pointing(Int)
  /// How fingers point on one paired Mac: the choice of Pointing's menu on the Mac's page, by the Mac's id there and
  /// the choice's place.
  case macPointing(String, Int)
  /// Opens a Mac's page from Settings, which closes, by the id of its row.
  case macPage(String)
  /// How fast Trackpad mode's pointer goes: the step of Settings' slider.
  case trackingSpeed(Int)
  /// Whether the pad's corner stands on its left: Left Hand's switch in Settings › Touch.
  case leftHanded(Bool)
  /// When a drag on the pad drops: Dragging's choice in Settings › Touch, by its place.
  case dragging(Int)
  /// Where files sent or pasted go on every Mac: Files' choice in Settings, by its place.
  case sentFiles(Int)
  /// Takes control or gives it back, from the menu bar.
  case toggleControl
  /// Takes control with a button whose place is the trackpad's once it goes.
  case takeOnPad
  /// Switches the Mac's apps, as ⌘Tab there, from the menu bar.
  case switchApps
  /// Opens the Mac's Spotlight, as ⌘Space there, from the menu bar.
  case spotlight
  /// Sends one of the Mac's commands there, with its own keys alone, from the menu named for the Mac.
  case macCommand(MacCommand)
  /// Shows the keys row while controlling, or hides it, from the menu bar.
  case toggleKeys
  /// Zooms the picture a step in, or out, from the menu bar or its keys while watching.
  case zoom(in: Bool)
  /// Brings Echo's keyboard up or puts it away, as the keys row's Keyboard key does, from a menu.
  case toggleKeyboard
  /// Switches how fingers point on the visit's Mac, Trackpad or Touch, kept for that Mac, from a menu.
  case switchPointing
  /// Skips the rest of the trackpad's lesson, which then shows only when asked for again.
  case skipLesson
  /// Asks for the trackpad's lesson again, from Help › Gestures or Settings › Touch: what is over the picture goes, and
  /// the lesson plays the next time the room is a trackpad.
  case showLesson
  /// Opens Help › Gestures, from the menu bar.
  case showGestures
  /// Closes Help › Gestures.
  case closeGestures
  /// Opened the command palette, by the keyboard's ⌘K or ⌃⌘K or by touch: its search field takes the keys either way.
  case openPalette
  /// Did something in the command palette.
  case palette(PaletteEvent)
  /// Opens the card that says what the device saves, from the bar's saving mark.
  case openSaving
  /// Closes that card.
  case closeSaving
  /// Whether Echo saves energy in Low Power Mode and Low Data Mode, from that card's switch.
  case saveEnergy(Bool)
  /// What the person does on the keys row.
  case keys(KeyRowEvent)
  /// What the person does on the strip of typed text over it.
  case strip(TypingStripEvent)
  /// What the person does with full screen.
  case fullScreen(FullScreenEvent)
  /// The room the Mac's picture has and what stands at its foot, the keys row and Echo's own keyboard, as the window
  /// lays them out.
  case pictureRoom(PictureRoom)
}
