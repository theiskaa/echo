/// Settings on iOS: a first page with this device's card and a row for each section, where it stands at its end, in
/// groups; each section's page; and the pages open over the first.
public struct MobileSettingsState: Equatable, Sendable {
  /// "Settings".
  public var title: String
  /// "Close", which VoiceOver reads for the button that closes Settings.
  public var close: String
  /// Whether Esc on a keyboard closes Settings: not while the control shortcut is recorded or a Mac's name and icon
  /// are changed, where Esc stops the recording or cancels the change, and Settings stays.
  public var closesOnEscape: Bool
  /// The pages open over the first, in the order they opened; the last shows.
  public var path: [MobileSettingsPage]
  /// The first page's rows, in their groups.
  public var sections: [[SettingsSectionRow]]
  /// This device, on its card at the top of the first page, with Edit….
  public var device: DeviceSummary
  /// The editor of this device's name, opened from its card, while it is open.
  public var deviceEditor: MacEditorState?
  /// Macs: the paired Macs, each with a page of its own, and the way to add one.
  public var macs: MobileMacsSettingsState
  /// Picture: Save Energy.
  public var picture: PicturePageState
  /// Keyboard: the keys row, and the hardware keyboard's control shortcut and switches.
  public var keyboard: MobileKeyboardSettingsState
  /// Touch: how fingers point on a Mac with no pick of its own, and the way to the gestures.
  public var touch: MobileTouchSettingsState
  /// The gestures on the Mac's picture, from Touch.
  public var gestures: GestureListState
  /// About: the app's name and version.
  public var about: AboutPageState

  /// Creates Settings.
  public init(
    title: String,
    close: String,
    closesOnEscape: Bool,
    path: [MobileSettingsPage],
    sections: [[SettingsSectionRow]],
    device: DeviceSummary,
    deviceEditor: MacEditorState?,
    macs: MobileMacsSettingsState,
    picture: PicturePageState,
    keyboard: MobileKeyboardSettingsState,
    touch: MobileTouchSettingsState,
    gestures: GestureListState,
    about: AboutPageState
  ) {
    self.title = title
    self.close = close
    self.closesOnEscape = closesOnEscape
    self.path = path
    self.sections = sections
    self.device = device
    self.deviceEditor = deviceEditor
    self.macs = macs
    self.picture = picture
    self.keyboard = keyboard
    self.touch = touch
    self.gestures = gestures
    self.about = about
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
