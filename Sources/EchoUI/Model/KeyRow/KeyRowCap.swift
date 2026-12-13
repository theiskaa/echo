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
  /// fingers on the screen".
  public var hint: String?
  /// A modifier's latch; nil for a key that doesn't latch.
  public var latch: Latch?
  /// The joystick's four arrows, which VoiceOver offers as its actions; none for any other key.
  public var parts: [KeyRowCap]
  /// Whether it is drawn filled, as a pressed key is, while what it opens is open: More while its tray is.
  public var isOn: Bool
  /// On ⌘, which shows the Mac's commands when held: the name of its action that shows them, "Show Commands", and
  /// its finger is told as it moves; nil on any other key.
  public var commands: String?
  /// Whether its face is drawn quiet, as a key that acts on the Mac and not on the line written in Line. It still
  /// presses.
  public var quiet: Bool

  /// Creates a key.
  public init(
    key: KeyRowKey,
    face: KeyRowFace,
    name: String,
    value: String? = nil,
    hint: String? = nil,
    latch: Latch? = nil,
    parts: [KeyRowCap] = [],
    isOn: Bool = false,
    commands: String? = nil,
    quiet: Bool = false
  ) {
    self.key = key
    self.face = face
    self.name = name
    self.value = value
    self.hint = hint
    self.latch = latch
    self.parts = parts
    self.isOn = isOn
    self.commands = commands
    self.quiet = quiet
  }

  /// The name its callout shows beside its face, and More's tray under it: none where the face already says it, as
  /// "F5".
  var calloutName: String? {
    guard case .word(let word) = face else {
      return name
    }
    return name.lowercased() == word.lowercased() ? nil : name
  }

  /// Whether VoiceOver reads it as a switch: a modifier, which latches.
  var isToggle: Bool {
    latch != nil
  }
}
