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
  /// it, and stops it before anything else at a newer ask, the lock, a failure or the session's end, as it does when
  /// the link fails. Nothing is made or captured until a viewer that may hear it asks, and nothing runs while it
  /// doesn't.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func sound(_ wires: Wires) async throws(LinkError) {
    var owned = Owned()
    do throws(LinkError) {
      for await cue in wires.soundCues {
        guard try await take(cue, &owned, wires) else {
          break
        }
      }
    } catch {
      await Self.stop(&owned.served, wires)
      throw error
    }
    await Self.stop(&owned.served, wires)
  }

  // Acts on one cue: false once the session is ending, as nothing is served after.
  private func take(_ cue: SoundCue, _ owned: inout Owned, _ wires: Wires) async throws(LinkError) -> Bool {
    switch cue {
    case .wanted(let wanted):
      guard wanted.request > owned.newest else {
        return true
      }
      owned.newest = wanted.request
      owned.waiting = nil
      await Self.stop(&owned.served, wires)
      try await consider(wanted, &owned, wires)
    case .ready(let ready):
      try await begin(ready, &owned, wires)
    case .locked(let locked):
      owned.locked = locked
      if locked, let request = owned.served?.request {
        await Self.stop(&owned.served, wires)
        try await answer(request, .stopped)
      }
      if let waiting = owned.waiting {
        owned.waiting = nil
        try await consider(waiting, &owned, wires)
      }
    case .failed(let epoch):
      guard let served = owned.served, served.epoch == epoch else {
        return true
      }
      await Self.stop(&owned.served, wires)
      try await answer(served.request, .stopped)
    case .ended:
      return false
    }
    return true
  }

  // Answers an ask: sets up the encoder and says configured when the gate opens, or says why not.
  private func consider(_ wanted: SoundWanted, _ owned: inout Owned, _ wires: Wires) async throws(LinkError) {
    let verdict = SoundGate.verdict(
      asked: wanted.profile,
      // A screen that can't be read counts as locked.
      locked: owned.locked.map { $0 || !sounding.unlockedHere() },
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
    let epoch = owned.epoch
    let line = SoundLine(epoch: epoch) { wires.sendSound.yield(($0, $1)) }
    guard
      let listening = sounding.prepare(
        profile,
        { line.carry($0) },
        { wires.hearSound.yield(.failed(epoch)) }
      ),
      let setup = SoundSetup(epoch: epoch, profile: profile, cookie: listening.cookie)
    else {
      return try await answer(wanted.request, .unavailable)
    }
    owned.served = Served(request: wanted.request, epoch: epoch, listening: listening, line: line)
    try await answer(wanted.request, .configured(setup))
  }

  // Starts the capture for the ready that names the setup waiting, once; any other ready starts nothing. A newer ask,
  // the lock or the end that came meanwhile stops it before a packet goes.
  private func begin(_ ready: SoundReady, _ owned: inout Owned, _ wires: Wires) async throws(LinkError) {
    guard var served = owned.served, !served.started, ready.request == served.request, ready.epoch == served.epoch
    else {
      return
    }
    guard wires.soundGuard.admits(served.request) else {
      await Self.stop(&owned.served, wires)
      return try await answer(ready.request, .stopped)
    }
    guard await served.listening.start() else {
      await Self.stop(&owned.served, wires)
      return try await answer(ready.request, .unavailable)
    }
    guard wires.soundGuard.open(served.line, for: served.request) else {
      await Self.stop(&owned.served, wires)
      return try await answer(ready.request, .stopped)
    }
    served.started = true
    owned.served = served
    try await answer(ready.request, .listening)
  }

  // Stops what is served, its line first, so nothing more is sent.
  private static func stop(_ served: inout Served?, _ wires: Wires) async {
    guard let current = served else {
      return
    }
    served = nil
    wires.soundGuard.close()
    current.line.close()
    await current.listening.stop()
  }

  private func answer(_ request: UInt32, _ answer: SoundAnswer) async throws(LinkError) {
    if let state = SoundState(request: request, answer: answer) {
      try await link.control.send(.sound(state))
    }
  }

  /// Sends the sound the owner hands on, the newest waiting while one goes, and only while its setup sends; a datagram
  /// that fails is dropped, never the session.
  ///
  /// - Parameter wires: What the session's tasks share.
  func sendSound(_ wires: Wires) async {
    for await (epoch, datagram) in wires.soundOut where wires.soundGuard.sends(epoch) {
      try? await link.datagrams.send(datagram)
    }
  }
}
