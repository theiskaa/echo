import SwiftUI

/// What Settings draws: the sidebar, back and forward with the section's name in the title band, and every section's
/// page, of which the chosen one shows.
public struct SettingsState: Equatable, Sendable {
  /// The sidebar, with the section chosen.
  public var sidebar: SettingsSidebarState
  /// Back and forward through the sections visited, before the section's name.
  public var history: SettingsHistoryState
  /// The chosen section's name, in the title band.
  public var sectionTitle: String
  /// Every section's page, in the sidebar's order. All are kept, so turning to another section only shows its page.
  public var pages: [SettingsPage]
  /// Where the window buttons end, which the toggle and the title band's words keep clear of
  /// (``MainLayout/windowButtons``).
  public var windowButtons: CGPoint
  /// The sheet that pairs an iPhone or iPad, while it is up or going away; nil otherwise.
  public var pairCode: PairCodeState?
  /// Whether that sheet is up: false as it goes away, which it does still drawn.
  public var showsPairCode: Bool

  /// Creates the state.
  public init(
    sidebar: SettingsSidebarState,
    history: SettingsHistoryState,
    sectionTitle: String,
    pages: [SettingsPage],
    windowButtons: CGPoint,
    pairCode: PairCodeState? = nil,
    showsPairCode: Bool = false
  ) {
    self.pairCode = pairCode
    self.showsPairCode = showsPairCode
    self.sidebar = sidebar
    self.history = history
    self.sectionTitle = sectionTitle
    self.pages = pages
    self.windowButtons = windowButtons
  }
}
