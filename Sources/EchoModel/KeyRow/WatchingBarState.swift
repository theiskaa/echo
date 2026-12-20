/// What stands in the keys row's place while the person watches a Mac that lets this device control it: that their
/// touches stay here, Actions on an iPhone, and Take Control, where the thumb already is; and the row's cards, so it
/// stands where they will. While the link is tried again, Take Control and its keys fade out in place and Actions
/// stays.
public struct WatchingBarState: Equatable, Sendable {
  /// "Your touches stay here".
  public var note: String
  /// "Take Control".
  public var take: String
  /// The control shortcut, beside Take Control once the person last used a hardware keyboard or pointer; nil otherwise.
  public var keys: String?
  /// The keys row's cards as taking control would show them, whose edges, height and middle the bar takes.
  public var cards: KeyRowCards
  /// "Actions", which opens the command palette, as on an iPhone; nil where the window's bar holds it, as on an iPad.
  public var actions: String?
  /// Whether Take Control can't take control now, as while the link is tried again, so it is faded out in place.
  public var reconnecting: Bool

  /// Creates the state.
  public init(
    note: String,
    take: String,
    keys: String? = nil,
    cards: KeyRowCards,
    actions: String? = nil,
    reconnecting: Bool = false
  ) {
    self.note = note
    self.take = take
    self.keys = keys
    self.cards = cards
    self.actions = actions
    self.reconnecting = reconnecting
  }
}
