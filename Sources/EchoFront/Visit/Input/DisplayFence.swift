import EchoWire

/// What waits while another of the Mac's displays is asked for and the Mac hasn't yet said it shows it: input that
/// lands at a place, the pointer's moves, a button going down, a scroll and Look Up, would land on whichever display
/// the Mac posts to by then, at a place the person saw on another, so none of it goes. Keys and text go as ever, and
/// so does what ends something begun before: a button's release and a scroll's end. A button whose press waited never
/// comes up, as it never went down, nor is it held in the pointer's moves after; a scroll or a coast whose beginning
/// waited never steps or ends, as it never began. Pure.
package nonisolated struct DisplayFence: Equatable {
  /// Whether a display asked for isn't yet shown.
  package private(set) var awaits = false
  // The buttons whose press waited, whose release goes nowhere.
  private var heldBack: Set<UInt8> = []
  // Whether the fingers' scroll and the coast after it began on the Mac and haven't ended there.
  private var scrolling = false
  private var coasting = false

  /// Nothing awaited, held back or open.
  package init() {}

  /// Another display is asked for: what lands at a place waits until it shows.
  package mutating func awaitDisplay() {
    awaits = true
  }

  /// The Mac shows the display asked for.
  package mutating func displayShown() {
    awaits = false
  }

  /// Everything held goes up: no press waits any longer, and no scroll or coast is open.
  package mutating func letGo() {
    heldBack = []
    scrolling = false
    coasting = false
  }

  /// What of a message goes to the Mac now.
  ///
  /// - Parameter message: The message.
  /// - Returns: It, without the buttons whose press waited; nil when none of it goes.
  package mutating func admit(_ message: InputMessage) -> InputMessage? {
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
      return admits(scroll) ? message : nil
    case .systemAction(let request) where request.action == .lookUp:
      return awaits ? nil : message
    case .letGo:
      letGo()
      return message
    default:
      return message
    }
  }

  // Whether a scroll goes: a beginning or a wheel's step only while no display is awaited, a step only of what began
  // and while none is, and an end only of what began, whenever.
  private mutating func admits(_ scroll: Scroll) -> Bool {
    guard scroll.phase != .none || scroll.momentum != .none else {
      return !awaits
    }
    let fingers = Self.admits(scroll.phase, open: &scrolling, awaits: awaits)
    let coast = Self.admits(scroll.momentum, open: &coasting, awaits: awaits)
    return fingers && coast
  }

  private static func admits(_ phase: ScrollPhase, open: inout Bool, awaits: Bool) -> Bool {
    switch phase {
    case .none:
      return true
    case .began, .mayBegin:
      open = !awaits
      return open
    case .changed:
      return open && !awaits
    case .ended, .cancelled:
      defer { open = false }
      return open
    }
  }

  private static func admits(_ momentum: ScrollMomentum, open: inout Bool, awaits: Bool) -> Bool {
    switch momentum {
    case .none:
      return true
    case .began:
      open = !awaits
      return open
    case .changed:
      return open && !awaits
    case .ended:
      defer { open = false }
      return open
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
