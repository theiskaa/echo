/// A section as Settings lists it, in the Mac's sidebar and on iOS's first page: its name, and where it stands.
public struct SettingsSectionRow: Equatable, Sendable, Identifiable {
  /// The section.
  public var section: SettingsSection
  /// Its name: "Devices".
  public var title: String
  /// Where it stands: before the chevron on iOS's first page, "Trackpad"; in the Mac's sidebar, what it waits for,
  /// which a dot at the row's end says; nil for nothing.
  public var value: String?

  /// Its identity in lists.
  public var id: SettingsSection {
    section
  }

  /// Creates the row.
  public init(section: SettingsSection, title: String, value: String? = nil) {
    self.section = section
    self.title = title
    self.value = value
  }
}
