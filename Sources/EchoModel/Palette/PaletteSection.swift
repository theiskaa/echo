/// A section of the command palette: its title, its rows in order, and, where none of them can run now, why, said once
/// under its title. While the person searches, one section with no title holds every row that matches, best first.
public struct PaletteSection: Equatable, Sendable, Identifiable {
  /// "Files"; nil for the one list shown while searching, which has no header.
  public var title: String?
  /// Its rows, in order.
  public var rows: [PaletteRow]
  /// Why none of its rows can run now, said once in place of each row's own; nil while any runs.
  public var reason: String?

  /// The section's identity: its title.
  public var id: String {
    title ?? ""
  }

  /// Creates a section.
  public init(title: String?, rows: [PaletteRow], reason: String? = nil) {
    self.title = title
    self.rows = rows
    self.reason = reason
  }
}
