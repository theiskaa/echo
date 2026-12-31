import EchoWire

/// What the viewer holds down on this Mac right now: so letting go releases exactly that, a key held repeats, and a
/// click or scroll carries the modifiers held with it.
struct InputState: Equatable {
  private(set) var keys: Set<UInt16> = []
  private(set) var buttons: Set<UInt8> = []
  private(set) var modifiers: Modifiers = []

  /// Notes a key or a button going down or up.
  ///
  /// - Parameter message: An input message.
  /// - Returns: Whether it is a key going down that was already down: a repeat.
  @discardableResult
  mutating func note(_ message: InputMessage) -> Bool {
    switch message {
    case .key(let key):
      modifiers = key.modifiers
      guard key.down else {
        keys.remove(key.code)
        return false
      }
      return !keys.insert(key.code).inserted
    case .click(let click):
      if click.down {
        buttons.insert(click.button)
      } else {
        buttons.remove(click.button)
      }
      return false
    // A window, an app or a command opened presses nothing. A system action's shortcut goes down and up as one unit
    // with its own modifiers, so nothing of it is held.
    case .frameAck, .pointer, .scroll, .letGo, .draggedOut, .clipboard, .paste, .text, .systemAction, .unlock,
      .open:
      return false
    }
  }

  /// Notes modifiers held with none of their keys pressed here, so letting go releases nothing for them.
  ///
  /// - Parameter modifiers: The modifiers.
  mutating func hold(_ modifiers: Modifiers) {
    self.modifiers = modifiers
  }

  /// What of `buttons` a pointer move carries: only those whose press was posted here.
  ///
  /// - Parameter buttons: The buttons the viewer says it holds.
  /// - Returns: Those held here too.
  func posted(_ buttons: PointerButtons) -> PointerButtons {
    var held: PointerButtons = []
    if self.buttons.contains(Click.primary) {
      held.insert(.left)
    }
    if self.buttons.contains(Click.secondary) {
      held.insert(.right)
    }
    if self.buttons.contains(where: { $0 >= Click.middle }) {
      held.insert(.other)
    }
    return buttons.intersection(held)
  }

  /// The button besides the primary and the secondary that a drag goes as: the lowest of those held, the same each
  /// move; the middle when none is.
  var otherButton: UInt8 {
    buttons.filter { $0 >= Click.middle }
      .min() ?? Click.middle
  }

  /// Every button held came up.
  mutating func buttonsUp() {
    buttons = []
  }

  /// The keys and buttons still down, to let go of: keys first, so no modifier stays down behind a button.
  var held: (keys: [UInt16], buttons: [UInt8]) {
    (keys.sorted(), buttons.sorted())
  }
}
