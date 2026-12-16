import EchoWire

/// One session's ask to hear the shared Mac. Nothing is asked until the person presses, and only of a shared Mac that
/// welcomed this viewer again, as one from before would end the session on the ask, over a datagram channel that
/// opened first, as a Mac that offers none could only fail it. Each ask has a new request, and only an answer to the
/// newest is taken. Setup goes in two steps: the Mac's configured answer, taken once, then this viewer's ready once its
/// decoder and output are made; only then does the Mac start, and only then does what arrives play. A configured
/// answer must bring a new epoch and a profile that costs no more than the one asked. Each of the Mac's words is
/// waited for from when it is due: its answer for ``SoundWaits/answer``, its listening once ready for as long as its
/// capture may take to start as well. A Mac that says nothing in that time is taken to have no sound, as a build that
/// welcomes again but has none drops the ask unread; one that says it is asking the person there is waited for without
/// a bound, until it answers or the person here stops. While the same ask stands, a change of the network that changes
/// the profile asks again in the new one.
struct SoundAsk: Sendable, Equatable {
  private enum Welcome: Equatable {
    case unknown
    case again
    case never
  }

  private enum Channel: Equatable {
    case closed
    case opening
    case open
    case gone
  }

  private struct Preparing: Equatable {
    let request: UInt32
    let epoch: UInt32
  }

  private var welcome = Welcome.unknown
  private var channel = Channel.closed
  // The newest request sent; 0 before the first.
  private var newest: UInt32 = 0
  // The profile the newest request asked for.
  private var asked: SoundProfile?
  // Whether the newest request asked for sound and the Mac hasn't ended it, so stopping tells it.
  private var outstanding = false
  // The highest epoch the Mac configured on the link; 0 before the first.
  private var highestEpoch: UInt32 = 0
  // How many waits for the Mac's word began.
  private var waits: UInt32 = 0
  // A profile wanted and not asked for yet, while the welcome or the channel is awaited.
  private var held: SoundProfile?
  // The setup being made ready, once configured.
  private var preparing: Preparing?
  // The asks and the setups a change of profile replaced since the person last pressed: the Mac stopping one of those
  // asks, or the output of one of those setups ending, as headphones taken out, stops the press they carry on, so the
  // newer ask a change of network made is never heard in its place.
  private var replaced: ClosedRange<UInt32>?
  private var movedFrom: Set<UInt32> = []
  // How many times the device's output had gone away as the press's last setup was made ready: one gone since, while
  // no speaker of the press was open to hear of it, stops the press as that speaker would have.
  private var lossesAtReady: UInt64?
  /// The wait for the Mac's next word on the newest request, while one runs: a number of its own, so a wait that ran
  /// out after the word came, or after another wait began, is told apart.
  private(set) var waitingOn: UInt32?
  /// How long the wait running lasts.
  private(set) var waitLasts = SoundWaits.answer
  /// Where the person's ask stands.
  private(set) var standing = SoundStanding.off
  /// The setup readied for the newest request, whose packets are played.
  private(set) var epoch: UInt32?
  /// The profile of the setup readied for the newest request.
  private(set) var profile: SoundProfile?

  /// The newest request sent; 0 before the first.
  var request: UInt32 {
    newest
  }

  /// Takes in one event.
  ///
  /// - Parameters:
  ///   - event: What happened.
  ///   - profile: The profile an ask asks for.
  ///   - losses: How many times the device's output has gone away.
  /// - Returns: What to do.
  mutating func take(_ event: SoundEvent, asking profile: SoundProfile = .poorPath, losses: UInt64 = 0) -> SoundSteps {
    switch event {
    case .pressed(true): want(profile)
    case .pressed(false): stop()
    case .welcomed: welcomed()
    case .spoke: spoke()
    case .opened(let opened): opened ? channelOpened() : unheard()
    case .answered(let state): answered(state)
    case .prepared(let request, let epoch, let ready):
      prepared(Preparing(request: request, epoch: epoch), ready, losses: losses)
    case .outputEnded(let epoch):
      epoch == self.epoch || epoch == preparing?.epoch || movedFrom.contains(epoch) ? stop() : SoundSteps()
    case .noAnswer(let wait): wait == waitingOn && standing == .starting ? stop(as: .unavailable) : SoundSteps()
    case .unheard: unheard()
    case .rerouted: reroute(profile)
    }
  }

  // Asked in another profile, the same ask stands: one waiting for the welcome or the channel takes it, and one asked
  // already asks again, what plays stopping until the new setup is ready.
  private mutating func reroute(_ profile: SoundProfile) -> SoundSteps {
    if held != nil {
      held = profile
      return SoundSteps()
    }
    guard standing.isActive, asked != profile else {
      return SoundSteps()
    }
    standing = .starting
    movedFrom.formUnion([epoch, preparing?.epoch].compactMap { $0 })
    preparing = nil
    epoch = nil
    self.profile = nil
    replaced = (replaced?.lowerBound ?? newest)...newest
    var steps = ask(profile)
    steps.silence = true
    return steps
  }

  private mutating func want(_ profile: SoundProfile) -> SoundSteps {
    guard !standing.isActive else {
      return SoundSteps()
    }
    guard channel != .gone else {
      standing = .lost
      return SoundSteps()
    }
    guard welcome != .never else {
      standing = .unavailable
      return SoundSteps()
    }
    standing = .starting
    held = profile
    replaced = nil
    return advance()
  }

  // The held profile is asked for once the Mac is known to read the ask and the channel is open; the channel is
  // opened the first time it is needed.
  private mutating func advance() -> SoundSteps {
    guard let profile = held, welcome == .again else {
      return SoundSteps()
    }
    switch channel {
    case .closed:
      channel = .opening
      var steps = SoundSteps()
      steps.errand = .openChannel
      return steps
    case .opening, .gone:
      return SoundSteps()
    case .open:
      held = nil
      return ask(profile)
    }
  }

  private mutating func ask(_ profile: SoundProfile?) -> SoundSteps {
    newest += 1
    asked = profile
    outstanding = profile != nil
    waitingOn = profile == nil ? nil : nextWait()
    waitLasts = SoundWaits.answer
    var steps = SoundSteps()
    if let wanted = SoundWanted(request: newest, profile: profile) {
      steps.errand = .say(.soundWanted(wanted))
    }
    return steps
  }

  private mutating func nextWait() -> UInt32 {
    waits &+= 1
    return waits
  }

  // The person stopped, or what was asked can't go on: what plays stops, and a Mac that was asked is told none.
  private mutating func stop(as standing: SoundStanding = .off) -> SoundSteps {
    let told = outstanding
    self.standing = standing
    held = nil
    pressEnded()
    epoch = nil
    profile = nil
    waitingOn = nil
    var steps = told ? ask(nil) : SoundSteps()
    steps.silence = true
    return steps
  }

  private mutating func welcomed() -> SoundSteps {
    welcome = .again
    return advance()
  }

  private mutating func spoke() -> SoundSteps {
    guard welcome == .unknown else {
      return SoundSteps()
    }
    welcome = .never
    guard held != nil else {
      return SoundSteps()
    }
    held = nil
    standing = .unavailable
    return SoundSteps()
  }

  private mutating func channelOpened() -> SoundSteps {
    guard channel == .opening else {
      return SoundSteps()
    }
    channel = .open
    return advance()
  }

  // The link's datagrams ended, or never opened: what was asked can't be heard, and no ask on the link can be.
  private mutating func unheard() -> SoundSteps {
    channel = .gone
    guard standing.isActive else {
      return SoundSteps()
    }
    return stop(as: .lost)
  }

  private mutating func answered(_ state: SoundState) -> SoundSteps {
    if case .stopped = state.answer, replaced?.contains(state.request) == true, standing != .off {
      return stop()
    }
    guard state.request == newest, outstanding else {
      return SoundSteps()
    }
    switch state.answer {
    case .asking:
      guard standing == .starting, preparing == nil, epoch == nil else {
        return SoundSteps()
      }
      standing = .asking
      waitingOn = nil
      return SoundSteps()
    case .configured(let setup):
      // Taken once: a second configured for the same ask, whatever its epoch, is not what this viewer readies.
      guard standing == .starting || standing == .asking, preparing == nil, epoch == nil else {
        return SoundSteps()
      }
      // An epoch used before could let an earlier setup's packets play, and a costlier profile isn't what was asked.
      guard setup.epoch > highestEpoch, let asked, setup.profile.costsNoMore(than: asked) else {
        return stop(as: .unavailable)
      }
      highestEpoch = setup.epoch
      preparing = Preparing(request: newest, epoch: setup.epoch)
      standing = .starting
      profile = setup.profile
      waitingOn = nil
      var steps = SoundSteps()
      steps.prepare = setup
      return steps
    case .listening:
      guard epoch != nil else {
        return SoundSteps()
      }
      waitingOn = nil
      standing = .on
      return SoundSteps()
    case .off, .stopped:
      return ended(as: .off)
    case .denied:
      return ended(as: .denied)
    case .unavailable:
      return ended(as: .unavailable)
    }
  }

  // The Mac ended the ask itself: what plays stops, and nothing more is said to it.
  private mutating func ended(as standing: SoundStanding) -> SoundSteps {
    self.standing = standing
    outstanding = false
    pressEnded()
    epoch = nil
    profile = nil
    waitingOn = nil
    var steps = SoundSteps()
    steps.silence = true
    return steps
  }

  // What a change of profile left behind goes with the press, so nothing of an earlier press ends a later state.
  private mutating func pressEnded() {
    preparing = nil
    movedFrom = []
    lossesAtReady = nil
  }

  // Only the setup being made ready is readied; one stopped or replaced meanwhile is let go by the stop itself.
  private mutating func prepared(_ made: Preparing, _ ready: Bool, losses: UInt64) -> SoundSteps {
    guard made == preparing, made.request == newest, standing == .starting else {
      return SoundSteps()
    }
    preparing = nil
    guard ready, let message = SoundReady(request: made.request, epoch: made.epoch) else {
      return stop(as: .unavailable)
    }
    if let since = lossesAtReady, losses > since {
      return stop()
    }
    lossesAtReady = losses
    epoch = made.epoch
    waitingOn = nextWait()
    waitLasts = SoundWaits.captureStart + SoundWaits.answer
    var steps = SoundSteps()
    steps.errand = .ready(.soundReady(message), epoch: made.epoch)
    return steps
  }
}
