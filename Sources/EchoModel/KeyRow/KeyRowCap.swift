/// One key on the keys row as it shows: what it is, its face, what VoiceOver reads for it, and, for a modifier, its
/// latch.
public struct KeyRowCap: Equatable, Sendable {
  /// The key.
  public var key: KeyRowKey
  /// What its face shows.
  public var face: KeyRowFace
  /// What VoiceOver calls it: "Escape", "Command", "Up Arrow".
  public var name: String
  /// What VoiceOver reads after its name: a modifier's latch, "Locked", or whether More shows the shortcut keys,
  /// "Shown".
  public var value: String?
  /// A command's keys as a Mac's menu writes them, "⌘Z", shown after its name in its callout; nil for a key that is its
  /// own keys.
  public var keys: String?
  /// What VoiceOver reads after a pause: what it does, or the gesture that does the same, "Or swipe up with three
  /// fingers on the screen".
  public var hint: String?
  /// A modifier's latch; nil for a key that doesn't latch.
  public var latch: Latch?
  /// The joystick's four arrows, which VoiceOver offers as its actions; none for any other key.
  public var parts: [KeyRowCap]
  /// Whether it is drawn filled, as a pressed key is, while what it turns on is on: More while the shortcut keys show.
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
    keys: String? = nil,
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
    self.keys = keys
    self.hint = hint
    self.latch = latch
    self.parts = parts
    self.isOn = isOn
    self.commands = commands
    self.quiet = quiet
  }

  /// The name its callout shows beside its face: none where the face already says it, as "F5".
  package var calloutName: String? {
    let word: String
    switch face {
    case .word(let shown): word = shown
    case .shortcut(let modifiers, let key): word = modifiers + key
    case .symbol, .pageArrow, .arrows, .more: return name
    }
    return name.lowercased() == word.lowercased() ? nil : name
  }

  /// Whether its callout shows over it while it is pressed: not for a word that says itself, as "F5", nor for the
  /// arrows, known by their faces, nor for ⌘ once it opened the Mac's commands, as it would lie on those the finger
  /// slides to.
  ///
  /// - Parameter panel: Whether the panel of the Mac's commands is open.
  /// - Returns: Whether it does.
  package func showsCallout(panel: Bool) -> Bool {
    switch key {
    case .left, .right, .up, .down: false
    case .command where panel: false
    default: calloutName != nil || keys != nil
    }
  }

  /// Whether its callout waits until a finger has rested on it: esc and tab, known by where they stand and tapped too
  /// often for a name each time.
  package var calloutRests: Bool {
    key == .escape || key == .tab
  }

  /// Whether VoiceOver reads it as a switch: a modifier, which latches.
  package var isToggle: Bool {
    latch != nil
  }
}
