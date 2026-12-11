/// One key on the keys row as it shows: what it is, its face, what VoiceOver reads for it, and, for a modifier, its
/// latch.
public struct KeyRowCap: Equatable, Sendable {
  /// The key.
  public var key: KeyRowKey
  /// What its face shows.
  public var face: KeyRowFace
  /// What VoiceOver calls it: "Escape", "Command", "Up Arrow".
  public var name: String
  /// What VoiceOver reads after its name: a modifier's latch, "Locked", or whether More's tray shows, "Shown".
  public var value: String?
  /// What VoiceOver reads after a pause: what it does, or the gesture that does the same, "Or swipe up with three
  /// fingers".
  public var hint: String?
  /// A modifier's latch; nil for a key that doesn't latch.
  public var latch: Latch?
  /// The arrow pad's four arrows, which VoiceOver offers as its actions; none for any other key.
  public var parts: [KeyRowCap]
  /// Whether it is drawn filled, as a pressed key is, while what it opens is open: More while its tray is.
  public var isOn: Bool

  /// Creates a key.
  public init(
    key: KeyRowKey,
    face: KeyRowFace,
    name: String,
    value: String? = nil,
    hint: String? = nil,
    latch: Latch? = nil,
    parts: [KeyRowCap] = [],
    isOn: Bool = false
  ) {
    self.key = key
    self.face = face
    self.name = name
    self.value = value
    self.hint = hint
    self.latch = latch
    self.parts = parts
    self.isOn = isOn
  }

  /// The name its callout shows beside its face: none where the face already says it, as "tab" or "F5" or "more" for
  /// More Keys.
  public var calloutName: String? {
    guard case .word(let word) = face else {
      return name
    }
    let named = name.lowercased()
    let said = word.lowercased()
    return named == said || named.hasPrefix(said + " ") ? nil : name
  }

  /// Whether VoiceOver reads it as a switch: a modifier, which latches.
  public var isToggle: Bool {
    latch != nil
  }
}
