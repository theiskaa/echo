import EchoFront
import EchoWire

/// A view's key presses read as the Mac's keys: where each key is on a Mac's keyboard (``HIDKeyCodes``), the modifiers
/// it goes with as iPadOS left them (``CommandPeriod``) and the character it types, with the modifier keys held
/// followed from their own presses (``ModifierKeys``); ⌘. goes as Esc where the person asks. Pure.
nonisolated struct PressReader: Equatable {
  /// A press as the Mac has it.
  struct Read: Equatable {
    /// Where the key is on a Mac's keyboard.
    let code: UInt16
    /// The modifiers it goes with.
    let modifiers: Modifiers
    /// Whether it is a modifier key.
    let isModifier: Bool
    /// The character it types with no modifier applied, as the Mac has it; nothing for a modifier key.
    let character: String
  }

  // The modifier keys held, as their own presses showed them.
  private var keys = ModifierKeys()
  // The keys whose down went to the Mac as Esc, as ⌘. does where it goes as Esc, whose ups go as Esc too, whatever
  // the up says.
  private var escapes: Set<Int> = []
  // Whether the modifier keys held stopped being known, as their ups went elsewhere, until a key's flags tell them.
  private var blind = false

  /// The modifiers of the modifier keys held.
  var held: Modifiers {
    keys.modifiers
  }

  /// The modifier keys held, as they go down on the Mac.
  var heldDowns: [Key] {
    keys.downs
  }

  /// A key went down, or came up.
  ///
  /// - Parameters:
  ///   - press: The press.
  ///   - down: Whether it went down.
  ///   - periodEscapes: Whether ⌘. goes as Esc, with the modifiers iPadOS left it, none.
  /// - Returns: The press as the Mac has it; nil for a key a Mac has no place for.
  mutating func read(_ press: KeyPress, down: Bool, periodEscapes: Bool = false) -> Read? {
    guard let code = HIDKeyCodes.code(press.usage) else {
      return nil
    }
    let flags = ModifierKeys.modifiers(press.flags)
    if KeyCode.isModifier(code) {
      let code = keys.counted(code, down: down)
      let modifiers = keys.note(code, down: down, flags: flags)
      return Read(code: code, modifiers: modifiers, isModifier: true, character: "")
    }
    let goesAsEscape =
      down
      ? periodEscapes && CommandPeriod.isCommandPeriod(usage: press.usage, isEscape: press.isEscape)
      : escapes.contains(press.usage)
    if down, goesAsEscape {
      escapes.insert(press.usage)
    } else if !down {
      escapes.remove(press.usage)
    }
    if goesAsEscape {
      let character = MobileKeyCharacters.mac(MobileKeyCharacters.escape)
      return Read(code: KeyCode.escape, modifiers: flags, isModifier: false, character: character)
    }
    return Read(
      code: code,
      modifiers: CommandPeriod.modifiers(usage: press.usage, isEscape: press.isEscape, flags: flags, held: held),
      isModifier: false,
      character: CommandPeriod.character(press.characters, usage: press.usage)
    )
  }

  /// Once the modifier keys held stopped being known, the first key's press tells them, a modifier key's too: each
  /// modifier it goes with that no modifier key held here holds was held down while the keys went elsewhere, and its
  /// left key stands for it until either of its keys comes up (``ModifierKeys/assume(_:)``).
  ///
  /// - Parameter modifiers: The modifiers the press goes with.
  /// - Returns: A down for each key taken as held, to go to the Mac before the press.
  mutating func assume(_ modifiers: Modifiers) -> [Key] {
    guard blind else {
      return []
    }
    blind = false
    let codes = keys.assume(modifiers)
    let held = keys.modifiers
    return codes.compactMap { Key(code: $0, down: true, modifiers: held) }
  }

  /// The modifier keys held are no longer known, as their ups may go elsewhere.
  mutating func forget() {
    keys = ModifierKeys()
    escapes = []
    blind = true
  }
}
