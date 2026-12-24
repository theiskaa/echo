/// Where the person types the other Mac's password at its lock screen, under the message that it is locked: what is
/// typed goes once and is never kept.
public struct UnlockEntry: Equatable, Sendable {
  /// What the empty field says: "Password", or "Unlocking Studio…" while what was sent is tried, as the field is
  /// already empty then.
  public var placeholder: String
  /// What the arrow that sends it is called: "Unlock".
  public var button: String
  /// The quiet line at the foot, that what is typed goes once and is never kept.
  public var footnote: String
  /// Why the last try left the Mac locked, under the field; nil while there is nothing to say.
  public var note: String?
  /// Whether the field waits, sending nothing: what was typed went and the Mac hasn't answered yet, or the Mac has gone
  /// quiet for a moment.
  public var isSending: Bool

  /// Creates the entry.
  public init(placeholder: String, button: String, footnote: String, note: String? = nil, isSending: Bool = false) {
    self.placeholder = placeholder
    self.button = button
    self.footnote = footnote
    self.note = note
    self.isSending = isSending
  }
}
