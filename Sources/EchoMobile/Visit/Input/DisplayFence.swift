import EchoWire

/// What waits while another of the Mac's displays is asked for and the Mac hasn't yet said it shows it: input that
/// lands at a place, the pointer's moves, a button going down and a scroll, would land on whichever display the Mac
/// posts to by then, at a place the person saw on another, so none of it goes. Keys and text go as ever, and so does
/// what ends something begun before: a button's release and a scroll's end. A button whose press waited never comes
/// up, as it never went down, nor is it held in the pointer's moves after. Pure.
nonisolated struct DisplayFence: Equatable {
  /// Whether a display asked for isn't yet shown.
  private(set) var awaits = false
  // The buttons whose press waited, whose release goes nowhere.
  private var heldBack: Set<UInt8> = []

  /// Another display is asked for: what lands at a place waits until it shows.
  mutating func awaitDisplay() {
    awaits = true
  }

  /// The Mac shows the display asked for.
  mutating func displayShown() {
    awaits = false
  }

  /// Everything held goes up: no press waits any longer.
  mutating func letGo() {
    heldBack = []
  }

  /// What of a message goes to the Mac now.
  ///
  /// - Parameter message: The message.
  /// - Returns: It, without the buttons whose press waited; nil when none of it goes.
  mutating func admit(_ message: InputMessage) -> InputMessage? {
    switch message {
    case .pointer(let pointer):
      return awaits ? nil : .pointer(withoutHeldBack(pointer))
    case .click(let click) where click.down:
      if awaits {
        heldBack.insert(click.button)
      }
      return awaits ? nil : message
    case .click(let click):
      return heldBack.remove(click.button) == nil ? message : nil
    case .scroll(let scroll):
      let ends = [.ended, .cancelled].contains(scroll.phase) || scroll.momentum == .ended
      return !awaits || ends ? message : nil
    case .letGo:
      letGo()
      return message
    default:
      return message
    }
  }

  // The pointer's move without the buttons whose press waited, which the Mac never had go down.
  private func withoutHeldBack(_ pointer: Pointer) -> Pointer {
    let held = heldBack.reduce(into: PointerButtons()) { $0.insert(PointerButtons(button: $1)) }
    guard !pointer.buttons.isDisjoint(with: held) else {
      return pointer
    }
    var moved = Pointer(x: pointer.x, y: pointer.y, buttons: pointer.buttons.subtracting(held)) ?? pointer
    moved.sent = pointer.sent
    return moved
  }
}
