import Observation

/// What a device saves while it shows a Mac, and the one owner of what that takes: it follows the device's signals
/// while its front end says a visit is under way, holds the heat step and waits for its next step down, and gives every
/// change to the visit. Made before the visit, whose facts read ``shown``, so what the visit shows of it follows the
/// device. Nothing watches the device while it isn't followed, and the heat step held cools by that time at the next
/// reading (``HeatSteps``). A device whose screen Echo doesn't keep lit, as a Mac's, never tells the visit a quiet
/// time.
@MainActor
@Observable
package final class VisitSaving {
  /// What the visit shows of it.
  package private(set) var shown: SavingShown
  /// The visit each change goes to, once it is made.
  @ObservationIgnored package weak var visit: Visit?
  @ObservationIgnored private let signals: DeviceSignals
  @ObservationIgnored private let quiet: ScreenQuiet?
  @ObservationIgnored private let saveEnergy: () -> Bool
  // Time on the front end's clock, which the heat's steps count by.
  @ObservationIgnored private let elapsed: () -> Duration
  // What the device last said, the heat step held, which outlasts a pause, and what the rule last made of them.
  @ObservationIgnored private var said = SavingFacts()
  @ObservationIgnored private var heat: HeatSteps
  @ObservationIgnored private var saved: Saving
  // Follows the device's signals while a visit is under way.
  @ObservationIgnored private var following: Task<Void, Never>?
  // Whether a visit was under way when it last moved on.
  @ObservationIgnored private var wasUnderWay = false
  // Follows Save Energy, between visits too, so the next one starts as the person last chose.
  @ObservationIgnored private var choosing: Following?
  // Waits for the heat's next step down; stopped as the device says something new or the signals stop.
  @ObservationIgnored private let cooling: Hold

  /// Creates the owner, saving nothing until the device is followed.
  ///
  /// - Parameters:
  ///   - signals: The device's signals.
  ///   - quiet: How long the device's screen stays lit for a still picture; nil where Echo doesn't keep it lit.
  ///   - heatAhead: How many steps sooner than its readings the device acts on its heat.
  ///   - saveEnergy: Reads whether the person lets Echo save.
  ///   - clock: The front end's clock, which the heat's steps wait on.
  ///   - elapsed: Time on that clock.
  package init(
    signals: DeviceSignals,
    quiet: ScreenQuiet?,
    heatAhead: Int,
    saveEnergy: @escaping () -> Bool,
    clock: any Clock<Duration>,
    elapsed: @escaping () -> Duration
  ) {
    self.signals = signals
    self.quiet = quiet
    self.saveEnergy = saveEnergy
    cooling = Hold(on: clock)
    self.elapsed = elapsed
    heat = HeatSteps(ahead: heatAhead)
    var facts = SavingFacts()
    facts.saveEnergy = saveEnergy()
    let nothing = SavingRule.saving(facts, heat: .cool, quiet: quiet)
    saved = nothing
    shown = nothing.shown(saveEnergy: facts.saveEnergy, usualQuiet: quiet?.usual)
    // Save Energy, turned on or off, acts at once.
    choosing = EchoFront.follow { [weak self] in
      self?.saveEnergy() ?? true
    } apply: { [weak self] _ in
      self?.save()
    }
  }

  /// The visit moved on: the device's signals are followed from a visit's start until it ends, and not between visits.
  /// One seen to begin only once its scene had left it, as a move queued before a pause, is followed from its resume.
  ///
  /// - Parameters:
  ///   - underWay: Whether a visit is under way, one that hasn't ended.
  ///   - left: Whether its scene left it; never so on a Mac.
  /// - Returns: Whether a visit ended with this move.
  @discardableResult
  package func visitMoved(underWay: Bool, left: Bool) -> Bool {
    let ended = wasUnderWay && !underWay
    if ended {
      stop()
    } else if underWay, !wasUnderWay, !left {
      follow()
    }
    wasUnderWay = underWay
    return ended
  }

  /// The device's signals are followed from here, the reading as it is now coming first; already followed, nothing
  /// changes.
  package func follow() {
    guard following == nil else {
      return
    }
    let readings = signals.follow()
    // Unstructured: follows the device while a visit is under way; cancelled as it pauses or ends, which ends the
    // stream and so stops what watches the device.
    following = Task { [weak self] in
      for await reading in readings {
        // A reading on its way as this was cancelled must not stand as the first one after the time unwatched.
        guard let self, !Task.isCancelled else {
          return
        }
        read(reading)
      }
    }
  }

  isolated deinit {
    end()
  }

  /// Nothing is followed from here on: called as its owner goes, as a visit that outlasts the owner holds this still.
  package func end() {
    choosing?.stop()
    stop()
  }

  /// Nothing watches the device from here, and no step down is waited for; the heat step held stays until the next
  /// reading, which counts the time between as cooling.
  package func stop() {
    following?.cancel()
    following = nil
    cooling.stop()
    heat.unwatched(at: elapsed())
  }

  // What the rules make of the device and of Save Energy now: given to the visit as it changes, shown and logged.
  // Then the heat's next step down is waited for, while the device is followed.
  private func save() {
    var facts = said
    facts.saveEnergy = saveEnergy()
    let next = SavingRule.saving(facts, heat: heat.held, quiet: quiet)
    let network = SavingRule.soundNetwork(facts)
    if let visit, network != visit.soundNetwork {
      visit.soundNetwork(network)
    }
    if next != saved {
      Log.saving.notice("Saving: \(next.logLine, privacy: .public)")
      if next.cap != saved.cap {
        visit?.cap(next.cap)
      }
      if next.quietAfter != saved.quietAfter, let quietAfter = next.quietAfter {
        visit?.sleepScreen(after: quietAfter)
      }
      saved = next
      shown = next.shown(saveEnergy: facts.saveEnergy, usualQuiet: quiet?.usual)
    }
    waitToCool()
  }

  private func read(_ reading: SavingFacts) {
    said = reading
    heat.read(reading.heat, at: elapsed())
    save()
  }

  private func waitToCool() {
    cooling.stop()
    guard following != nil, let due = heat.nextStepDown else {
      return
    }
    cooling.start(for: due - elapsed()) { [weak self] in
      guard let self else {
        return
      }
      heat.settle(at: elapsed())
      save()
    }
  }
}
