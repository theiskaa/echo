/// A section as Settings lists it: in the Mac's sidebar, its name; on iOS's first page, also where it stands.
public struct SettingsSectionRow: Equatable, Sendable, Identifiable {
  /// The section.
  public var section: SettingsSection
  /// Its name: "Sharing".
  public var title: String
  /// Where it stands, before the chevron on iOS's first page: "iPad", "⌘ /", "0.1.0"; nil for nothing.
  public var value: String?
  /// A count in a badge in the value's place, as of the paired Macs; nil for none.
  public var badge: String?
  /// The names on its page the Mac's search found, under it in the sidebar while something is searched.
  public var found: [String]

  /// Its identity in lists.
  public var id: SettingsSection {
    section
  }

  /// Creates the row.
  public init(
    section: SettingsSection,
    title: String,
    value: String? = nil,
    badge: String? = nil,
    found: [String] = []
  ) {
    self.section = section
    self.title = title
    self.value = value
    self.badge = badge
    self.found = found
  }
}
