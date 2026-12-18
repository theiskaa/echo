/// A section's page: the line saying what it is for, and its rows. The title band names the section.
public struct SettingsPage: Equatable, Sendable {
  /// The section it is.
  public var section: SettingsSection
  /// What the section is for, in one line; nil for none.
  public var lead: String?
  /// Its rows.
  public var content: SettingsContent

  /// Creates the page.
  public init(section: SettingsSection, lead: String?, content: SettingsContent) {
    self.section = section
    self.lead = lead
    self.content = content
  }
}
