import Foundation

/// A Mac's page as iOS shows it: the page every front end draws, and what iOS adds to it. Above Open, what to do on a
/// Mac that isn't sharing, or the field for this device's name until it first pairs. Below it, for a Mac out of reach
/// that can't be reached away, that Local Network is off for Echo, while it is, and what it takes to reach it away; and
/// for a paired Mac, its facts and the rows that rename and forget it.
public struct MobileMacPageState: Equatable, Sendable {
  /// The page.
  public var page: MacPageState
  /// The symbol before the words of the button that opens the Mac; nil where they stand alone.
  public var openSymbol: String?
  /// What that button sends: to watch the Mac or to control it, where its words say so; otherwise to open it.
  public var openEvent: MobileEvent
  /// That button's name for VoiceOver, with the Mac's; nil where its words say enough.
  public var openSpoken: String?
  /// What to do on a Mac that isn't sharing, a step each, with the names of what to choose there in bold; none
  /// otherwise.
  public var steps: [AttributedString]
  /// The other way to open the Mac, beside that button; nil where it isn't offered.
  public var other: OtherOpenState?
  /// In Open's place, what to know before pairing again with a Mac that answered with another key; nil otherwise.
  public var otherKey: OtherKeyNoteState?
  /// The field for this device's name, until it first pairs.
  public var naming: NameFieldState?
  /// How to reach a Mac out of reach away from its network, when no route there is kept.
  public var away: AwayNoteState?
  /// That Local Network is off for Echo, over ``away``; nil while it isn't, and where a route away is kept.
  public var localNetwork: LocalNetworkNoteState?
  /// When a paired Mac was last opened, its address and how fingers point on it.
  public var facts: MacFactsState?
  /// Rename and Forget This Device, for a paired Mac.
  public var links: MacLinksState?

  /// Whether the button that opens the Mac is the one thing to do, drawn blue: not while turning Local Network on is.
  public var isPrimary: Bool {
    localNetwork?.isPrimary != true
  }

  /// Creates the page.
  public init(
    page: MacPageState,
    openSymbol: String? = nil,
    openSpoken: String? = nil,
    openEvent: MobileEvent,
    steps: [AttributedString] = [],
    other: OtherOpenState? = nil,
    otherKey: OtherKeyNoteState? = nil,
    naming: NameFieldState? = nil,
    away: AwayNoteState? = nil,
    localNetwork: LocalNetworkNoteState? = nil,
    facts: MacFactsState? = nil,
    links: MacLinksState? = nil
  ) {
    self.page = page
    self.openSymbol = openSymbol
    self.openSpoken = openSpoken
    self.openEvent = openEvent
    self.steps = steps
    self.other = other
    self.otherKey = otherKey
    self.naming = naming
    self.away = away
    self.localNetwork = localNetwork
    self.facts = facts
    self.links = links
  }
}
