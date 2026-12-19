import EchoWire

/// The scroll sequences posted on this Mac and still open: the fingers' own, from its beginning to its end, and the
/// coast after their lift, from its first step to its last. A step or an end of a sequence goes only while it is open,
/// so this Mac never posts one whose beginning it never posted, or one it closed already; and whatever is open can be
/// closed at once, as the display changes, or everything is let go. Pure.
struct ScrollSequences {
  private var contact = false
  private var momentum = false

  /// Whether a scroll goes: a step or an end of the fingers' sequence or of the coast only while it is open.
  ///
  /// - Parameter scroll: The scroll.
  /// - Returns: Whether it goes.
  func admits(_ scroll: Scroll) -> Bool {
    let contactGoes =
      switch scroll.phase {
      case .changed, .ended, .cancelled: contact
      case .none, .began, .mayBegin: true
      }
    let momentumGoes =
      switch scroll.momentum {
      case .changed, .ended: momentum
      case .none, .began: true
      }
    return contactGoes && momentumGoes
  }

  /// The scrolls that close what is open: the fingers' sequence cancelled, the coast ended, each with no movement.
  var closing: [Scroll] {
    [
      contact ? Scroll(dx: 0, dy: 0, lines: false, phase: .cancelled, momentum: .none) : nil,
      momentum ? Scroll(dx: 0, dy: 0, lines: false, phase: .none, momentum: .ended) : nil,
    ]
    .compactMap(\.self)
  }

  /// A scroll was posted: a beginning opens its sequence, an end closes it.
  ///
  /// - Parameter scroll: The scroll.
  mutating func posted(_ scroll: Scroll) {
    switch scroll.phase {
    case .began, .mayBegin:
      contact = true
    case .ended, .cancelled:
      contact = false
    case .changed, .none:
      break
    }
    switch scroll.momentum {
    case .began:
      momentum = true
    case .ended:
      momentum = false
    case .changed, .none:
      break
    }
  }
}
