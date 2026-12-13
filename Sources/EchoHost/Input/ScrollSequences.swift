import EchoLink
import EchoWire

/// The scroll sequences posted on this Mac and still open: the fingers' own, from its beginning to its end, and the
/// coast after their lift, from its first step to its last. A step or an end of a sequence goes only while it is open,
/// so this Mac never posts one whose beginning it never posted, or one it closed already; and whatever is open can be
/// closed at once, as the display changes, or everything is let go. For each, when it began, its steps and the gaps
/// between them, for the log of a debug build, so a trial's scrolls can be read afterwards. Pure.
struct ScrollSequences {
  /// One sequence while it is open.
  private struct Open {
    var began: Duration
    var last: Duration
    var steps = 1
    var gaps = Spread(.time)
  }

  private static let millisecond = Duration.milliseconds(1)

  private var contact: Open?
  private var momentum: Open?

  /// Whether a scroll goes: a step or an end of the fingers' sequence or of the coast only while it is open.
  ///
  /// - Parameter scroll: The scroll.
  /// - Returns: Whether it goes.
  func admits(_ scroll: Scroll) -> Bool {
    let contactGoes =
      switch scroll.phase {
      case .changed, .ended, .cancelled: contact != nil
      case .none, .began, .mayBegin: true
      }
    let momentumGoes =
      switch scroll.momentum {
      case .changed, .ended: momentum != nil
      case .none, .began: true
      }
    return contactGoes && momentumGoes
  }

  /// The scrolls that close what is open: the fingers' sequence cancelled, the coast ended, each with no movement.
  var closing: [Scroll] {
    [
      contact.map { _ in Scroll(dx: 0, dy: 0, lines: false, phase: .cancelled, momentum: .none) },
      momentum.map { _ in Scroll(dx: 0, dy: 0, lines: false, phase: .none, momentum: .ended) },
    ]
    .compactMap(\.self)
  }

  /// A scroll was posted.
  ///
  /// - Parameters:
  ///   - scroll: The scroll.
  ///   - time: When.
  /// - Returns: The line of each sequence it ended.
  mutating func posted(_ scroll: Scroll, at time: Duration) -> [String] {
    var lines: [String] = []
    switch scroll.phase {
    case .began, .mayBegin:
      contact = Open(began: time, last: time)
    case .changed:
      Self.step(&contact, at: time)
    case .ended, .cancelled:
      Self.step(&contact, at: time)
      lines += [Self.line(of: contact, "contact", closed: scroll.phase == .ended ? "ended" : "cancelled", at: time)]
        .compactMap(\.self)
      contact = nil
    case .none:
      break
    }
    switch scroll.momentum {
    case .began:
      momentum = Open(began: time, last: time)
    case .changed:
      Self.step(&momentum, at: time)
    case .ended:
      Self.step(&momentum, at: time)
      lines += [Self.line(of: momentum, "momentum", closed: "ended", at: time)]
        .compactMap(\.self)
      momentum = nil
    case .none:
      break
    }
    return lines
  }

  private static func step(_ open: inout Open?, at time: Duration) {
    guard var sequence = open else {
      return
    }
    sequence.steps += 1
    sequence.gaps.add(UInt64(max(.zero, (time - sequence.last) / .nanoseconds(1))))
    sequence.last = time
    open = sequence
  }

  private static func line(of open: Open?, _ kind: String, closed: String, at time: Duration) -> String? {
    open.map { sequence in
      [
        "run=trackpad side=mac",
        "scroll=\(kind)",
        "steps=\(sequence.steps)",
        "span=\(Int(((time - sequence.began) / millisecond).rounded()))",
        "closed=\(closed)",
        "gaps=\(sequence.gaps.line)",
      ]
      .joined(separator: " ")
    }
  }
}
