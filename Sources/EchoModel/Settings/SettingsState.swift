/// What the Mac's Settings draws: the sidebar, the title band, and the chosen section's page.
public struct SettingsState: Equatable, Sendable {
  /// The sidebar, with the section chosen.
  public var sidebar: SettingsSidebarState
  /// The title band over the page.
  public var header: SettingsHeaderState
  /// The chosen section's page.
  public var page: SettingsContent
  /// The sheet that pairs an iPhone or iPad, while it is up or going away; nil otherwise.
  public var pairCode: PairCodeState?
  /// Whether that sheet is up: false as it goes away, which it does still drawn.
  public var showsPairCode: Bool

  /// Creates the state.
  public init(
    sidebar: SettingsSidebarState,
    header: SettingsHeaderState,
    page: SettingsContent,
    pairCode: PairCodeState? = nil,
    showsPairCode: Bool = false
  ) {
    self.sidebar = sidebar
    self.header = header
    self.page = page
    self.pairCode = pairCode
    self.showsPairCode = showsPairCode
  }
}
