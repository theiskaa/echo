/// Settings on iOS, which are about Echo on this device, as each Mac has its page on the home: a first page with this
/// device's name, a row for each section, Files' menu, the switches for haptics, Save Energy and Start in Control, and
/// the app's name, version and a line on it at the foot; each section's page; and the pages open over the first.
public struct MobileSettingsState: Equatable, Sendable {
  /// "Settings".
  public var title: String
  /// "Close", which VoiceOver reads for the button that closes Settings.
  public var close: String
  /// Whether Esc on a keyboard closes Settings: not while the control shortcut is recorded or a Mac's name and icon
  /// are changed, or this device's name is, where Esc stops the recording or cancels the change, and Settings stays;
  /// nor over a shortcut the person changed, which would go with it.
  public var closesOnEscape: Bool
  /// The pages open over the first, in the order they opened; the last shows.
  public var path: [MobileSettingsPage]
  /// The first page's rows that open a section's page, in one group.
  public var sections: [SettingsSectionRow]
  /// This device's name, at the top of the first page, changed where it stands.
  public var device: DeviceNameState
  /// Files' menu, after the sections' rows: where files sent or pasted go on every Mac, placed where the person works
  /// or saved in the Mac's Downloads, in Echo.
  public var files: MenuRowState
  /// Under the group: what Files is for, and what it leaves alone.
  public var filesFootnote: String
  /// The switch for Echo's haptics, over Save Energy's; nil where the device plays none.
  public var haptics: SwitchRowState?
  /// Save Energy's switch, on the first page.
  public var saveEnergy: SwitchRowState
  /// Under it, what it does: "Fewer frames a second in Low Power Mode and Low Data Mode."
  public var saveEnergyNote: String
  /// Start in Control's switch, on the first page.
  public var startInControl: SwitchRowState
  /// Under it, what it does: "Take control as soon as a device opens, when it lets you."
  public var startInControlNote: String
  /// Keyboard: the keys row, and the hardware keyboard's control shortcut and switches.
  public var keyboard: MobileKeyboardSettingsState
  /// Touch: how fingers point on a Mac with no pick of its own, and the way to the gestures.
  public var touch: MobileTouchSettingsState
  /// Full Screen: what stands at the sides, when it goes, and how the picture moves.
  public var fullScreen: MobileFullScreenSettingsState
  /// The gestures on the Mac's picture, from Touch.
  public var gestures: GestureListState
  /// At the first page's foot, the app's name and version: "Echo 0.1.0".
  public var aboutTitle: String
  /// Under them: "The screen you open comes straight to you. No account, no servers."
  public var aboutNote: String

  /// Creates Settings.
  public init(
    title: String,
    close: String,
    closesOnEscape: Bool,
    path: [MobileSettingsPage],
    sections: [SettingsSectionRow],
    device: DeviceNameState,
    files: MenuRowState,
    filesFootnote: String,
    haptics: SwitchRowState?,
    saveEnergy: SwitchRowState,
    saveEnergyNote: String,
    startInControl: SwitchRowState,
    startInControlNote: String,
    keyboard: MobileKeyboardSettingsState,
    touch: MobileTouchSettingsState,
    fullScreen: MobileFullScreenSettingsState,
    gestures: GestureListState,
    aboutTitle: String,
    aboutNote: String
  ) {
    self.title = title
    self.close = close
    self.closesOnEscape = closesOnEscape
    self.path = path
    self.sections = sections
    self.device = device
    self.files = files
    self.filesFootnote = filesFootnote
    self.haptics = haptics
    self.saveEnergy = saveEnergy
    self.saveEnergyNote = saveEnergyNote
    self.startInControl = startInControl
    self.startInControlNote = startInControlNote
    self.keyboard = keyboard
    self.touch = touch
    self.fullScreen = fullScreen
    self.gestures = gestures
    self.aboutTitle = aboutTitle
    self.aboutNote = aboutNote
  }

  /// A section's name, as its row on the first page says it, which its page's bar shows.
  ///
  /// - Returns: Its name; empty for a section the first page doesn't list.
  public func title(of section: SettingsSection) -> String {
    sections.first { $0.section == section }?
      .title ?? ""
  }

  /// Customize Keys.
  ///
  /// - Parameter place: Where the keys stand.
  /// - Returns: The page.
  public func editor(of place: KeysPlace) -> KeyRowEditorState {
    switch place {
    case .row: keyboard.editor
    case .sides: fullScreen.editor
    }
  }
}
