import EchoLink
import EchoWire

extension HostSession {
  /// What decides whether and where the focus there is followed: what the picture now shows, this Mac's displays as
  /// listed anew, whether the viewer wants focus, or the gate opening or shutting.
  enum Follow {
    case shown(Shown)
    case displays
    case wanted(Bool)
    case gate

    /// Whether the display followed may have other bounds since: a new picture's mode, or displays arranged anew.
    var changesBounds: Bool {
      switch self {
      case .shown, .displays: true
      case .wanted, .gate: false
      }
    }
  }

  /// What the picture shows: its display, and whether only a part of it, whose focus is followed whether the viewer
  /// wants it or not.
  struct Shown: Equatable {
    let display: UInt32
    let part: Bool
  }

  /// What has the pointer's shape looked at while the viewer rests: its input, once posted, or the time since the last
  /// look.
  enum PointerCue {
    case input
    case beat
  }

  // How often the pointer's shape is read for a while after the viewer's input: a new shape is at most this late. A
  // read takes a median 0.76 ms (p95 2.6 ms, on macOS 26.2) and costs Echo 0.32 to 0.39 ms of CPU, about 0.7% of one
  // core at this beat.
  private static let pointerBeat = Duration.milliseconds(50)
  // How many reads at that beat follow input: two seconds of them, as what a click brings often comes more than half a
  // second after it. Not measured: a choice.
  private static let pointerReads = 40
  // How often it is read while the viewer rests, so how late a shape that changes by itself may be, as a wait cursor
  // going. Not measured: a choice, a twentieth of the reads.
  private static let pointerRest = Duration.seconds(1)
  // The least time between two focuses sent, at most ten a second.
  private static let focusGap = Duration.milliseconds(100)
  // How long after the viewer's input the focus is looked at, for the app to have moved it. Not measured: a guess.
  private static let lookAfter = Duration.milliseconds(100)

  /// While this viewer controls and the screen is unlocked, the pointer's shape is read and told when it changed, and
  /// once as control starts or comes back. It is read 20 times a second for two seconds as the session starts, and
  /// until two to four seconds after the viewer's last input; then once a second, a wait the next input ends. While
  /// control is gone only whether it came back is looked at, once a second, or 50 ms after input, and nothing is read.
  /// Of a shape macOS doesn't give nothing is told, so the viewer's pointer keeps the one it had; the log says so once.
  ///
  /// - Parameters:
  ///   - read: Reads the pointer's shape.
  ///   - wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func pointer(_ read: @Sendable () async -> PointerShape?, _ wires: Wires) async throws(LinkError) {
    let gate = wires.gate
    var cues = wires.pointerCues.makeAsyncIterator()
    var said: PointerShape?
    var gaveNone = false
    var quick = Self.pointerReads
    while true {
      if quick > 0 {
        quick -= 1
        guard (try? await waits.pause(Self.pointerBeat)) != nil else {
          return
        }
      } else {
        // Input cancels this wait alone, never a read or a send: a send cancelled reads as the link closed.
        async let _: Void = rest(wires)
        guard let cue = await cues.next() else {
          return
        }
        if cue == .input {
          quick = Self.pointerReads
          continue
        }
      }
      // Asked again once read, as the read may be slow: a shape read across a lock or the session handed over is
      // never told.
      let stops = gate.stops
      guard gate.goes(.keys, since: stops) else {
        said = nil
        quick = 0
        continue
      }
      let shape = await read()
      guard gate.goes(.keys, since: stops) else {
        said = nil
        quick = 0
        continue
      }
      guard let shape else {
        if !gaveNone {
          gaveNone = true
          Log.sharing.notice("macOS gives no pointer shape: the viewer's stays as it is")
        }
        continue
      }
      if shape != said {
        try await link.control.send(.pointerShape(shape))
        said = shape
      }
    }
  }

  // The time between two looks at the pointer's shape while the viewer rests, then the cue for the next.
  private func rest(_ wires: Wires) async {
    if (try? await waits.pause(Self.pointerRest)) != nil {
      wires.cuePointer.yield(.beat)
    }
  }

  /// The focus there is followed, each change told, while the picture shows to a viewer that controls, with the screen
  /// unlocked, and the viewer wants focus or the picture shows a region, and stops being followed the moment any of
  /// these ends. Following goes to the main actor only when the display followed changes, so a viewer that never wants
  /// focus and shows a whole display never waits on it.
  ///
  /// - Parameter wires: What the session's tasks share.
  func followFocus(_ wires: Wires) async {
    let gate = wires.gate
    var shown: Shown?
    var wanted = false
    var followed: UInt32?
    var asked = false
    for await change in wires.follows {
      switch change {
      case .shown(let said):
        shown = said
      case .wanted(let said):
        wanted = said
      case .displays, .gate:
        break
      }
      let now = shown.flatMap { shown in
        gate.allows(.keys) && (wanted || shown.part) ? shown.display : nil
      }
      let asking = now != nil && wanted
      guard now != followed else {
        // Each new picture of the display followed, and each change of the displays, reads its bounds again, so the
        // caret is told where the picture shows it; and whether the viewer wants the focus is told as it changes.
        if now != nil, change.changesBounds || asking != asked {
          asked = asking
          await posting.follow(now, asking)
        }
        continue
      }
      if followed == nil {
        Log.sharing.notice("Following the focus")
      } else if now == nil {
        Log.sharing.notice("Stopped following the focus")
      }
      followed = now
      asked = asking
      wires.following.withLock { $0 = now != nil }
      wires.focusSent.withLock { $0 = nil }
      await posting.follow(now, asking)
    }
  }

  /// Each look at the focus waits for the input that brought it to be posted, behind whatever held it, as a drop, then
  /// for the app to have moved it; one that comes once the focus isn't followed finds nothing to look at, and one made
  /// once input stopped being taken since its input, as the session is handed over or across a lock and an unlock, the
  /// gate's or posting's own, isn't made: asked as the wait ends, and again just before the look.
  ///
  /// - Parameter wires: What the session's tasks share.
  func lookAtFocus(_ wires: Wires) async {
    let gate = wires.gate
    let posting = posting
    for await (look, stops, locks) in wires.looks {
      await posting.settled()
      guard (try? await waits.pause(Self.lookAfter)) != nil else {
        return
      }
      let goes: @Sendable () -> Bool = { gate.goes(.keys, since: stops) && posting.lockState() == (false, locks) }
      if goes() {
        await posting.look(look, goes)
      }
    }
  }

  /// The focus followed goes as it changes, at most ten a second, the newest waiting, never the same twice in a row
  /// while followed; none that was waiting as the gate shut or following stopped.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func focus(_ wires: Wires) async throws(LinkError) {
    for await focus in posting.focuses
    where wires.gate.allows(.keys) && wires.following.withLock({ $0 }) {
      let new = wires.focusSent.withLock { sent in
        defer { sent = focus }
        return sent != focus
      }
      guard new else {
        continue
      }
      try await link.control.send(.focus(focus))
      guard (try? await waits.pause(Self.focusGap)) != nil else {
        return
      }
    }
  }

  /// Each system action this Mac couldn't carry out goes back as action off, while the viewer may still control it.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func refusals(_ wires: Wires) async throws(LinkError) {
    for await action in posting.refusals where wires.gate.allows(.keys) {
      try await link.control.send(.actionOff(ActionOff(action)))
    }
  }
}
