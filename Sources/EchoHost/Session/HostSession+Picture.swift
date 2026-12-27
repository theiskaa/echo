import EchoLink
import EchoWire

extension HostSession {
  /// The displays go first, and again whenever they change. A listing with no display, or one that fails for a reason
  /// other than Screen Recording, which needs Echo reopened, is tried again every ``recheck`` until the viewer has a
  /// display to show, and the viewer is told again only when what it finds differs. macOS 26.2 lists no display while
  /// it sleeps, as with the lid closed, and a session begun then saw no change as it woke, so it never got its picture.
  /// Once a display was found, a listing that fails is only tried again: a picture may be running, which says itself if
  /// it stops.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func describe(_ wires: Wires) async throws(LinkError) {
    var changes = capturing.displayChanges.makeAsyncIterator()
    var found = false
    repeat {
      var said: Result<Displays, HostError>?
      while true {
        let listing = await Result(catching: capturing.displays)
        // A listing given up as the session ends tells the viewer nothing.
        guard !Task.isCancelled else {
          return
        }
        if listing != said {
          if found, listing == .failure(.captureFailed) {
            Log.picture.error("The displays couldn't be listed again; they are tried again")
          } else {
            try await tell(listing, wires)
          }
          said = listing
        }
        guard !Self.settles(listing) else {
          if case .success = listing {
            found = true
          }
          break
        }
        guard (try? await waits.pause(Self.recheck)) != nil else {
          return
        }
      }
      wires.follow.yield(.displays)
    } while await changes.next() != nil
  }

  // Sends the displays, or the notice of why they couldn't be listed.
  private func tell(_ listing: Result<Displays, HostError>, _ wires: Wires) async throws(LinkError) {
    switch listing {
    case .success(let displays):
      try await link.control.send(.displays(displays))
    case .failure(let error):
      try await sayPictureProblem(error.notice, wires)
    }
  }

  // Whether a listing needs no other: a display to show, or Screen Recording off, which only the person here can
  // change.
  private static func settles(_ listing: Result<Displays, HostError>) -> Bool {
    switch listing {
    case .success(let displays): !displays.list.isEmpty
    case .failure(let error): error == .screenRecordingOff
    }
  }

  /// The newest viewport wins: a resize that comes while the picture is starting replaces any that waits. Once the
  /// session is ended from here or handed over, none starts the picture again. Each picture started is told before
  /// its focus is followed, so no focus comes ahead of the picture it belongs to, and names the viewport it was started
  /// for, which input is placed on from then: the viewer places none on a picture it sees until the start of its
  /// newest viewport. The picture is made for the viewport whatever its number, so the same one told again is the
  /// same picture, asked for again. Each start names its place too, one more each time it captures another display
  /// than the start before, as capture found it, which input goes to with it: input aimed at another place lands
  /// nowhere.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func start(_ wires: Wires) async throws(LinkError) {
    var place: UInt32 = 0
    var placed: UInt32?
    for await viewport in wires.viewports where !wires.gate.isShut {
      var picture = viewport
      picture.ask = 0
      let wanted: @Sendable () -> Bool = { wires.wants(viewport) }
      switch await Result(catching: { () async throws(HostError) in try await capturing.start(picture, wanted) }) {
      case .success(var started):
        started.answers = viewport.ask
        if started.display != placed {
          place &+= 1
          placed = started.display
        }
        started.place = place
        posting.show(started.display, place)
        try await link.control.send(.streamStarted(started))
        wires.follow.yield(.shown(Shown(display: started.display, part: started.region != nil)))
      case .failure(let error):
        Log.picture.error("The picture didn't start: \(String(describing: error), privacy: .public)")
        try await sayPictureProblem(error.notice, wires)
      }
    }
  }

  /// Sends each frame as it is encoded, and tells the picture of one that never left or that the link took only after
  /// a wait. None goes once the session is ended from here, handed over or its tasks are ending.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func send(_ wires: Wires) async throws(LinkError) {
    var measure = HostMeasure()
    // The run's last moments are logged however the session ends.
    defer {
      if let line = measure.last(at: HostTime.now()) {
        Log.picture.notice("Measured: \(line, privacy: .public)")
      }
    }
    for await encoded in capturing.frames where !wires.gate.isShut {
      let waiting = capturing.frames.count
      var flags: FrameFlags = encoded.isKey ? .keyFrame : []
      if encoded.isSharpening {
        flags.insert(.sharpening)
      }
      guard
        let frame = Frame(
          id: encoded.id,
          generation: encoded.generation,
          flags: flags,
          qp: encoded.qp,
          capturedAt: encoded.capturedAt,
          encodedAt: encoded.encodedAt,
          parameterSets: encoded.parameterSets,
          units: encoded.units
        )
      else {
        Log.picture.error("A frame too large for the wire was dropped")
        capturing.dropped(encoded.id)
        continue
      }
      let handing = HostTime.now()
      try await link.video.send(frame)
      let handed = HostTime.now()
      if LinkEstimate.isBlocked(waited: handed - handing) {
        capturing.blocked(handed)
      }
      // The link has it: the picture may make the next, told after any cut so the next is sized to it.
      capturing.frames.passedOn()
      // The second before this frame: after a still spell it may have ended long before this frame began to leave.
      if let line = measure.line(at: handing) {
        Log.picture.notice("Measured: \(line, privacy: .public)")
      }
      measure.left(encoded, handing: handing, handed: handed, waiting: waiting, dropped: capturing.frames.dropped)
      #if DEBUG
        if let line = measure.slow(encoded, handing: handing, handed: handed, waiting: waiting) {
          Log.picture.notice("Measured: \(line, privacy: .public)")
        }
      #endif
    }
  }

  /// Tells the viewer each problem the picture reports.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func forward(_ wires: Wires) async throws(LinkError) {
    for await notice in capturing.notices {
      try await sayPictureProblem(notice, wires)
    }
  }

  // A picture that stopped takes its sound with it, here and at once, before the viewer is told: sound plays only
  // beside a live picture, and only a new press brings it back. One the person here stopped ends the session as Stop
  // does, and its goodbye is what the viewer hears.
  private func sayPictureProblem(_ notice: Notice, _ wires: Wires) async throws(LinkError) {
    switch notice {
    case .pictureFailed, .screenRecordingOff:
      wires.soundGuard.expire()
    case .ended:
      await ties.told(notice)
      return
    default:
      break
    }
    try await say(notice)
  }
}
