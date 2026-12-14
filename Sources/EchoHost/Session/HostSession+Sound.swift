import EchoLink
import EchoWire

extension HostSession {
  // The setup the viewer hears, or waits to: its request and epoch, its capture, and its line to the sender.
  private struct Served {
    let request: UInt32
    let epoch: UInt32
    let listening: Listening
    let line: SoundLine
    var started = false
  }

  // What the sound owner keeps between cues.
  private struct Owned {
    var served: Served?
    var newest: UInt32 = 0
    var epoch: UInt32 = 0
    var locked: Bool?
    // The newest ask, while it waits for the lock to be read.
    var waiting: SoundWanted?
  }

  /// Owns the Mac's sound for the session's life: answers the newest ask, starts capture only for the ready that names
  /// it, and stops it before anything else at a newer ask, the lock, a failure or the session's end. Nothing is made
  /// or captured until a viewer that may hear it asks, and nothing runs while it doesn't.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func sound(_ wires: Wires) async throws(LinkError) {
    var owned = Owned()
    defer {
      owned.served?.line.close()
    }
    for await cue in wires.soundCues {
      switch cue {
      case .wanted(let wanted):
        guard wanted.request > owned.newest else {
          continue
        }
        owned.newest = wanted.request
        owned.waiting = nil
        await Self.stop(&owned.served)
        try await consider(wanted, &owned, wires)
      case .ready(let ready):
        try await begin(ready, &owned)
      case .locked(let locked):
        owned.locked = locked
        if locked, let request = owned.served?.request {
          await Self.stop(&owned.served)
          try await answer(request, .stopped)
        }
        if let waiting = owned.waiting {
          owned.waiting = nil
          try await consider(waiting, &owned, wires)
        }
      }
    }
    await Self.stop(&owned.served)
  }

  // Answers an ask: sets up the encoder and says configured when the gate opens, or says why not.
  private func consider(_ wanted: SoundWanted, _ owned: inout Owned, _ wires: Wires) async throws(LinkError) {
    let verdict = SoundGate.verdict(
      asked: wanted.profile,
      locked: owned.locked,
      allowed: await ties.mayHear(),
      carries: await link.datagrams.open()
    )
    let profile: SoundProfile
    switch verdict {
    case .wait:
      owned.waiting = wanted
      return
    case .off:
      return try await answer(wanted.request, .off)
    case .denied:
      return try await answer(wanted.request, .denied)
    case .unavailable:
      return try await answer(wanted.request, .unavailable)
    case .listen(let listened):
      profile = listened
    }
    owned.epoch = owned.epoch == .max ? 1 : owned.epoch + 1
    let line = SoundLine(epoch: owned.epoch) { wires.sendSound.yield($0) }
    guard let listening = sounding.prepare(profile, { line.carry($0) }),
      let setup = SoundSetup(epoch: owned.epoch, profile: profile, cookie: listening.cookie)
    else {
      return try await answer(wanted.request, .unavailable)
    }
    owned.served = Served(request: wanted.request, epoch: owned.epoch, listening: listening, line: line)
    try await answer(wanted.request, .configured(setup))
  }

  // Starts the capture for the ready that names the setup waiting, once; any other ready starts nothing.
  private func begin(_ ready: SoundReady, _ owned: inout Owned) async throws(LinkError) {
    guard var served = owned.served, !served.started, ready.request == served.request, ready.epoch == served.epoch
    else {
      return
    }
    guard await served.listening.start() else {
      await Self.stop(&owned.served)
      return try await answer(ready.request, .unavailable)
    }
    served.started = true
    owned.served = served
    try await answer(ready.request, .listening)
  }

  // Stops what is served, the line first, so nothing more is sent.
  private static func stop(_ served: inout Served?) async {
    guard let current = served else {
      return
    }
    served = nil
    current.line.close()
    await current.listening.stop()
  }

  private func answer(_ request: UInt32, _ answer: SoundAnswer) async throws(LinkError) {
    if let state = SoundState(request: request, answer: answer) {
      try await link.control.send(.sound(state))
    }
  }

  /// Sends the sound the owner hands on, the newest waiting while one goes; a datagram that fails is dropped, never
  /// the session.
  ///
  /// - Parameter wires: What the session's tasks share.
  func sendSound(_ wires: Wires) async {
    for await datagram in wires.soundOut {
      try? await link.datagrams.send(datagram)
    }
  }
}
