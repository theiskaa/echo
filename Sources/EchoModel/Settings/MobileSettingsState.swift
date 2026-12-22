/// Settings on iOS: a first page with this device's name, a row for each section, where it stands at its end, Save
/// Energy's switch, and the app's name, version and a line on it at the foot; each section's page; and the pages open
/// over the first.
public struct MobileSettingsState: Equatable, Sendable {
  /// "Settings".
  public var title: String
  /// "Close", which VoiceOver reads for the button that closes Settings.
  public var close: String
  /// Whether Esc on a keyboard closes Settings: not while the control shortcut is recorded or a Mac's name and icon
  /// are changed, or this device's name is, where Esc stops the recording or cancels the change, and Settings stays.
  public var closesOnEscape: Bool
  /// The pages open over the first, in the order they opened; the last shows.
  public var path: [MobileSettingsPage]
  /// The first page's rows, in their groups.
  public var sections: [[SettingsSectionRow]]
  /// This device's name, at the top of the first page, changed where it stands.
  public var device: DeviceNameState
  /// Macs: the paired Macs, each with a page of its own, and the way to add one.
  public var macs: MobileMacsSettingsState
  /// Save Energy's switch, on the first page.
  public var saveEnergy: SwitchRowState
  /// Under it, what it does: "Fewer pictures a second in Low Power Mode and Low Data Mode."
  public var saveEnergyNote: String
  /// Keyboard: the keys row, and the hardware keyboard's control shortcut and switches.
  public var keyboard: MobileKeyboardSettingsState
  /// Touch: how fingers point on a Mac with no pick of its own, and the way to the gestures.
  public var touch: MobileTouchSettingsState
  /// The gestures on the Mac's picture, from Touch.
  public var gestures: GestureListState
  /// At the first page's foot, the app's name and version: "Echo 0.1.0 (1)".
  public var aboutTitle: String
  /// Under them: "Your Mac's screen comes straight to you. No account, no servers."
  public var aboutNote: String

  /// Creates Settings.
  public init(
    title: String,
    close: String,
    closesOnEscape: Bool,
    path: [MobileSettingsPage],
    sections: [[SettingsSectionRow]],
    device: DeviceNameState,
    macs: MobileMacsSettingsState,
    saveEnergy: SwitchRowState,
    saveEnergyNote: String,
    keyboard: MobileKeyboardSettingsState,
    touch: MobileTouchSettingsState,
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
    self.macs = macs
    self.saveEnergy = saveEnergy
    self.saveEnergyNote = saveEnergyNote
    self.keyboard = keyboard
    self.touch = touch
    self.gestures = gestures
    self.aboutTitle = aboutTitle
    self.aboutNote = aboutNote
  }

  /// A section's name, as its row on the first page says it, which its page's bar shows.
  ///
  /// - Returns: Its name; empty for a section the first page doesn't list.
  public func title(of section: SettingsSection) -> String {
    let rows = sections.joined()
    return rows.first { $0.section == section }?
      .title ?? ""
  }
}
