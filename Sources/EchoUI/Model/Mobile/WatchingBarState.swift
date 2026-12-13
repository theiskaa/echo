/// What stands in the keys row's place while the person watches a Mac that lets this device control it: that their
/// touches stay here, and Take Control, where the thumb already is; and the row's cards, so it stands where they will.
public struct WatchingBarState: Equatable, Sendable {
  /// "Your touches stay here".
  public var note: String
  /// "Take Control".
  public var take: String
  /// The control shortcut, beside Take Control once the person last used a hardware keyboard or pointer; nil otherwise.
  public var keys: String?
  /// The keys row's cards as taking control would show them, whose edges, height and middle the bar takes.
  public var cards: KeyRowCards

  /// Creates the state.
  public init(note: String, take: String, keys: String? = nil, cards: KeyRowCards) {
    self.note = note
    self.take = take
    self.keys = keys
    self.cards = cards
  }
}
