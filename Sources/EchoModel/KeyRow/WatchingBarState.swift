/// What stands in the keys row's place while the person watches a Mac that lets this device control it: Actions and
/// Take Control, where the thumb already is; the row's cards, so it stands where they will; and that their
/// touches stay here, which the trackpad under the picture says. While the link is tried again, Take Control is off in
/// place and Actions stays.
public struct WatchingBarState: Equatable, Sendable {
  /// "Your touches stay here".
  public var note: String
  /// "Take Control".
  public var take: String
  /// The control shortcut, beside Take Control once the person last used a hardware keyboard or pointer; nil otherwise.
  public var keys: String?
  /// The keys row's cards as taking control would show them, whose edges, height and middle the bar takes.
  public var cards: KeyRowCards
  /// Whether the keys row comes once control is taken, so Take Control stands in its place.
  public var row: Bool
  /// "Actions", which opens the command palette.
  public var actions: String
  /// Whether Take Control can't take control now, as while the link is tried again, so it is off in place.
  public var reconnecting: Bool
  /// Bumped each time the person tries to use the picture while only watching: Take Control bounces once.
  public var pulse: Int

  /// Creates the state.
  public init(
    note: String,
    take: String,
    keys: String? = nil,
    cards: KeyRowCards,
    row: Bool = true,
    actions: String,
    reconnecting: Bool = false,
    pulse: Int = 0
  ) {
    self.note = note
    self.take = take
    self.keys = keys
    self.cards = cards
    self.row = row
    self.actions = actions
    self.reconnecting = reconnecting
    self.pulse = pulse
  }
}
