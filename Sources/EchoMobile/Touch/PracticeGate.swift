import EchoWire

/// What of the stage's input reaches the Mac while the trackpad's lesson is practised: keys and what the keys row
/// sends, but no move of the pointer, click, scroll or drag, which the pad answers here as practice, so a first try
/// never moves, clicks or drags anything on the Mac the person didn't mean to. A press or a scroll that began as
/// practice stays practice to its end, after the lesson too, and one that began for real stays real to its end, its
/// coast too, so the Mac never gets an up whose down it never had, a drag's move with no press, a scroll's end or its
/// coast with no start, or a start with no end. A let go starts it all over. Pure.
nonisolated struct PracticeGate {
  // The buttons pressed as practice, still down here.
  private var pressed: Set<UInt8> = []
  // Whether the scroll gesture last begun began as practice: the rest of it and its coast go as it went.
  private var scrollPractised = false
  // Whether a move of the pointer was held back as practice since the Mac was last told where it is drawn.
  private var movedHere = false

  /// Whether a button pressed as practice is still down.
  var holds: Bool {
    !pressed.isEmpty
  }

  /// Whether the scroll gesture last begun began as practice, as the rest of it goes.
  var scrollsAsPractice: Bool {
    scrollPractised
  }

  /// A scroll gesture began, or a wheel stepped: it is practice to its end if the lesson is practised now.
  ///
  /// - Parameter practising: Whether the lesson is practised now.
  mutating func scrollBegan(practising: Bool) {
    scrollPractised = practising
  }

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
      if practising {
        movedHere = true
      }
      return !practising && (pointer.buttons.isEmpty || pressed.isEmpty)
    case .scroll(let scroll):
      return scrolls(scroll, practising: practising)
    case .letGo:
      letGo()
      return true
    default:
      return true
    }
  }

  /// Whether the Mac is to be told where the pointer is drawn, as practice moved it here alone; asked once, as it is
  /// then told.
  ///
  /// - Returns: Whether practice moved the pointer since the Mac was last told.
  mutating func pointerToTell() -> Bool {
    defer { movedHere = false }
    return movedHere
  }

  /// Everything was let go on the Mac: nothing practised is held back any more.
  mutating func letGo() {
    pressed = []
    scrollPractised = false
  }

  // A new scroll gesture or a wheel's step goes unless practised; the rest of a gesture and its coast go as it began.
  private mutating func scrolls(_ scroll: Scroll, practising: Bool) -> Bool {
    let carriesOn = scroll.momentum != .none || [.changed, .ended, .cancelled].contains(scroll.phase)
    if !carriesOn {
      scrollBegan(practising: practising)
    }
    return !scrollPractised
  }
}
