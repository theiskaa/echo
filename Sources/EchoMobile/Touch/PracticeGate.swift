import EchoWire

/// What of the stage's input reaches the Mac while the trackpad's lesson is practised: the pointer's moves, keys and
/// what the keys row sends, but no click, scroll or drag, which the pad answers here as practice, so a first try never
/// clicks or drags something on the Mac the person didn't mean to. A press or a scroll that began as practice stays
/// practice to its end, after the lesson too, so the Mac never gets an up whose down it never had, a drag's move with
/// no press, or a scroll's end or its coast with no start. A let go starts it all over. Pure.
nonisolated struct PracticeGate {
  // The buttons pressed as practice, still down here.
  private var pressed: Set<UInt8> = []
  // Whether a scroll began as practice and hasn't ended.
  private var scrolling = false

  /// Whether a message goes to the Mac.
  ///
  /// - Parameters:
  ///   - message: The message.
  ///   - practising: Whether the lesson is practised now.
  /// - Returns: Whether it goes.
  mutating func passes(_ message: InputMessage, practising: Bool) -> Bool {
    switch message {
    case .click(let click) where click.down:
      if practising {
        pressed.insert(click.button)
      }
      return !practising
    case .click(let click):
      return pressed.remove(click.button) == nil
    case .pointer(let pointer):
      return pointer.buttons.isEmpty || (!practising && pressed.isEmpty)
    case .scroll(let scroll):
      return scrolls(scroll, practising: practising)
    case .letGo:
      letGo()
      return true
    default:
      return true
    }
  }

  /// Everything was let go on the Mac: nothing practised is held back any more.
  mutating func letGo() {
    pressed = []
    scrolling = false
  }

  // A scroll goes unless practised: one practised holds back the rest of its gesture and its coast, until a new
  // gesture begins or a wheel steps, which go once practice is over.
  private mutating func scrolls(_ scroll: Scroll, practising: Bool) -> Bool {
    guard !practising else {
      scrolling = true
      return false
    }
    let carriesOn = scroll.momentum != .none || [.changed, .ended, .cancelled].contains(scroll.phase)
    if scrolling, carriesOn {
      return false
    }
    scrolling = false
    return true
  }
}
