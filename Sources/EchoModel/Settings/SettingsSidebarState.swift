/// The sidebar of the Mac's Settings: this Mac at its top, with the switch that shares it, and the sections under it.
public struct SettingsSidebarState: Equatable, Sendable {
  /// This Mac's name.
  public var name: String
  /// The SF Symbol for its icon.
  public var symbol: String
  /// The switch that shares this Mac, whose detail says whether it is shared: "Sharing is on".
  public var share: SwitchRowState
  /// Whether something keeps this Mac from being shared or needs the person there, which its page says.
  public var hasProblem: Bool
  /// The sections, in groups that stand apart. A value says what one waits for: "Echo needs a permission".
  public var groups: [[SettingsSectionRow]]
  /// The section chosen.
  public var selected: SettingsSection
  /// What VoiceOver calls the sidebar.
  public var label: String

  /// Creates the sidebar.
  public init(
    name: String,
    symbol: String,
    share: SwitchRowState,
    hasProblem: Bool,
    groups: [[SettingsSectionRow]],
    selected: SettingsSection,
    label: String
  ) {
    self.name = name
    self.symbol = symbol
    self.share = share
    self.hasProblem = hasProblem
    self.groups = groups
    self.selected = selected
    self.label = label
  }
}
