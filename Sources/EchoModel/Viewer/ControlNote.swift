/// The note for the first moments of control: "Your keys and clicks go to Studio", the control shortcut, "gives back";
/// said to a finger, one sentence with no key: "Your taps and typing go to Studio. Tap Watch to stop."
public struct ControlNote: Equatable, Sendable {
  /// The words before the key.
  public var lead: String
  /// The key, as a cap; nil for none.
  public var keys: String?
  /// The words after the key; nil where the lead says it all.
  public var tail: String?

  /// Creates the note.
  public init(lead: String, keys: String?, tail: String?) {
    self.lead = lead
    self.keys = keys
    self.tail = tail
  }
}
