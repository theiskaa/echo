/// A Mac's page as iOS shows it: the page every front end draws, and what iOS adds to it. Above Open, the field for
/// this device's name until it first pairs. Below it, for a Mac out of reach that can't be reached away, how to reach
/// it there, in place of the page's own note; and for a paired Mac, its facts and the links that rename and forget it.
public struct MobileMacPageState: Equatable, Sendable {
  /// The page.
  public var page: MacPageState
  /// The field for this device's name, until it first pairs.
  public var naming: NameFieldState?
  /// How to reach a Mac out of reach away from its network, when no route there is kept.
  public var away: AwayNoteState?
  /// When a paired Mac was last opened, its address and how fingers point on it.
  public var facts: MacFactsState?
  /// Rename… and Forget, for a paired Mac.
  public var links: MacLinksState?

  /// Creates the page.
  public init(
    page: MacPageState,
    naming: NameFieldState? = nil,
    away: AwayNoteState? = nil,
    facts: MacFactsState? = nil,
    links: MacLinksState? = nil
  ) {
    self.page = page
    self.naming = naming
    self.away = away
    self.facts = facts
    self.links = links
  }
}
