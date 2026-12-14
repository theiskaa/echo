import EchoWire

/// One session's ask to hear the shared Mac. Nothing is asked until the person presses, and only of a shared Mac that
/// welcomed this viewer again, as one from before would end the session on the ask. Each ask has a new request, and
/// only an answer to the newest is taken. Setup goes in two steps: the Mac's configured answer, then this viewer's
/// ready once its decoder and output are made; only then does the Mac start. A configured answer must bring a new
/// epoch and a profile that costs no more than the one asked. Each of the Mac's words is waited for ``answerLimit``
/// from when it is due; a Mac that says nothing in that time is taken to have no sound, as a build that welcomes again
/// but has none drops the ask unread.
struct SoundAsk: Sendable, Equatable {
  /// How long the Mac's word is waited for: its answer is one round trip, and making its encoder a few milliseconds.
  static let answerLimit = Duration.seconds(2)

  private enum Welcome: Equatable {
    case unknown
    case again
    case never
  }

  private var welcome = Welcome.unknown
  // The newest request sent; 0 before the first.
  private var newest: UInt32 = 0
  // The profile the newest request asked for.
  private var asked: SoundProfile?
  // The highest epoch the Mac configured on the link; 0 before the first.
  private var highestEpoch: UInt32 = 0
  // How many waits for the Mac's word began.
  private var waits: UInt32 = 0
  // A profile asked for before the Mac said whether it reads the ask.
  private var held: SoundProfile?
  // Whether the link's datagrams ended, so nothing can be heard on it.
  private var deaf = false
  /// The wait for the Mac's next word on the newest request, while one runs: a number of its own, so a wait that ran
  /// out after the word came, or after another wait began, is told apart.
  private(set) var waitingOn: UInt32?
  /// Where the person's ask stands.
  private(set) var standing = SoundStanding.off
  /// The setup readied for the newest request, whose packets are played.
  private(set) var epoch: UInt32?

  /// The newest request sent; 0 before the first.
  var request: UInt32 {
    newest
  }

  /// Takes in one event.
  ///
  /// - Parameters:
  ///   - event: What happened.
  ///   - profile: The profile an ask asks for.
  /// - Returns: What to do.
  mutating func take(_ event: SoundEvent, asking profile: SoundProfile = .poorPath) -> SoundSteps {
    switch event {
    case .pressed(true): want(profile)
    case .pressed(false): stop()
    case .toggled: standing == .starting || standing == .on ? stop() : want(profile)
    case .unheard: unheard()
    case .welcomed: welcomed()
    case .spoke: spoke()
    case .answered(let state): answered(state)
    case .prepared(let request, let epoch): prepared(request, epoch: epoch)
    case .noAnswer(let request): noAnswer(request)
    }
  }

  private mutating func want(_ profile: SoundProfile) -> SoundSteps {
    guard standing != .starting, standing != .on else {
      return SoundSteps()
    }
    standing = .starting
    guard !deaf else {
      standing = .unavailable
      return SoundSteps()
    }
    switch welcome {
    case .again:
      return ask(profile)
    case .unknown:
      held = profile
      return SoundSteps()
    case .never:
      standing = .unavailable
      return SoundSteps()
    }
  }

  private mutating func ask(_ profile: SoundProfile?) -> SoundSteps {
    newest += 1
    asked = profile
    waitingOn = profile == nil ? nil : nextWait()
    var steps = SoundSteps()
    if let wanted = SoundWanted(request: newest, profile: profile) {
      steps.send = [.soundWanted(wanted)]
    }
    return steps
  }

  private mutating func nextWait() -> UInt32 {
    waits &+= 1
    return waits
  }

  // The person stopped, or what was asked can't go on: what plays stops, and a Mac that was asked is told none.
  private mutating func stop(as standing: SoundStanding = .off) -> SoundSteps {
    let asked = self.standing == .starting || self.standing == .on
    self.standing = standing
    held = nil
    epoch = nil
    waitingOn = nil
    var steps = asked && welcome == .again && newest > 0 ? ask(nil) : SoundSteps()
    steps.silence = true
    return steps
  }

  private mutating func welcomed() -> SoundSteps {
    welcome = .again
    guard let held else {
      return SoundSteps()
    }
    self.held = nil
    return ask(held)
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

  private mutating func answered(_ state: SoundState) -> SoundSteps {
    guard state.request == newest, standing == .starting || standing == .on else {
      return SoundSteps()
    }
    switch state.answer {
    case .configured(let setup):
      guard standing == .starting, epoch == nil else {
        return SoundSteps()
      }
      // An epoch used before could let an earlier setup's packets play, and a costlier profile isn't what was asked.
      guard setup.epoch > highestEpoch, let asked, setup.profile.costsNoMore(than: asked) else {
        return stop(as: .unavailable)
      }
      highestEpoch = setup.epoch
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
    epoch = nil
    waitingOn = nil
    var steps = SoundSteps()
    steps.silence = true
    return steps
  }

  // The link's datagrams ended: what was asked can't be heard, and no ask on the link can be.
  private mutating func unheard() -> SoundSteps {
    deaf = true
    guard standing == .starting || standing == .on else {
      return SoundSteps()
    }
    return stop(as: .unavailable)
  }

  private mutating func prepared(_ request: UInt32, epoch: UInt32?) -> SoundSteps {
    guard request == newest, standing == .starting, self.epoch == nil else {
      return SoundSteps()
    }
    guard let epoch, let ready = SoundReady(request: request, epoch: epoch) else {
      return stop(as: .unavailable)
    }
    self.epoch = epoch
    waitingOn = nextWait()
    var steps = SoundSteps()
    steps.send = [.soundReady(ready)]
    return steps
  }

  private mutating func noAnswer(_ wait: UInt32) -> SoundSteps {
    guard wait == waitingOn, standing == .starting else {
      return SoundSteps()
    }
    return stop(as: .unavailable)
  }
}
