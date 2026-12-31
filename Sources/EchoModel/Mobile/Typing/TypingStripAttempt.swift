/// A line kept apart from the field: a send that may not have reached the Mac, text that can't go as it is, one that
/// waits its turn, or what was typed over a paused picture.
public struct TypingStripAttempt: Equatable, Sendable, Identifiable {
  /// Its place among those kept, by which it is brought back or discarded.
  public var id: Int
  /// Its text, from its start, a line break or tab shown by its symbol; or the signs of keys alone.
  public var text: String
  /// "May not have reached Studio" over the first of those; nil for a line under the same words.
  public var heading: String?
  /// "Return was asked for too.", which VoiceOver reads for the ↩ after it; nil where none was.
  public var returned: String?
  /// "Hidden, as it may be a password", which VoiceOver reads in place of a text with dots; nil for one with none.
  public var hidden: String?
  /// "Return", which VoiceOver reads for ↵ and the other signs of keys alone, which nothing brings back to edit; nil
  /// for text.
  public var keys: String?
  /// "Send", which VoiceOver reads for the ✓ of words said and never sent; nil while they can't go, and for any other
  /// line.
  public var send: String?

  /// What VoiceOver reads: the text or the keys, or that it is hidden, and that Return was asked for.
  public var spoken: String {
    let read = hidden ?? keys ?? text
    return returned.map { "\(read). \($0)" } ?? read
  }

  /// Creates the line.
  public init(
    id: Int,
    text: String,
    heading: String? = nil,
    returned: String? = nil,
    hidden: String? = nil,
    keys: String? = nil,
    send: String? = nil
  ) {
    self.id = id
    self.text = text
    self.heading = heading
    self.returned = returned
    self.hidden = hidden
    self.keys = keys
    self.send = send
  }
}
