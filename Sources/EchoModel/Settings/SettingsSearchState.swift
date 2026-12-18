/// The search at the top of the Mac's sidebar: what is typed, its words, and the section Return opens.
public struct SettingsSearchState: Equatable, Sendable {
  /// What is typed; empty while nothing is searched.
  public var query: String
  /// "Search", in the field while it is empty.
  public var prompt: String
  /// What VoiceOver calls the button that empties the field.
  public var clear: String
  /// "No Results", in the sidebar's place while nothing matches.
  public var empty: String
  /// The first section that matches, which Return opens; nil while nothing is searched or nothing matches.
  public var firstMatch: SettingsSection?

  /// Creates the search.
  public init(query: String, prompt: String, clear: String, empty: String, firstMatch: SettingsSection?) {
    self.query = query
    self.prompt = prompt
    self.clear = clear
    self.empty = empty
    self.firstMatch = firstMatch
  }

  /// Whether something is searched, so the sidebar lists what matches rather than every section.
  public var isSearching: Bool {
    !query.isEmpty
  }
}
