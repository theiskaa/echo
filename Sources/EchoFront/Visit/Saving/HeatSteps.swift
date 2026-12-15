/// The heat step the stage holds, so Echo never flips at a boundary: a hotter reading takes its step at once, and a
/// cooler one brings the step down one level a minute after the reading fell below it, each further level a minute
/// after the last. A reading back up to the step within the minute keeps it. Time nobody watched the device counts as
/// cooling: the first reading after it stands as from when the watching stopped, so a step held as a visit ended is
/// gone by a visit an hour later on a cool device, and half a minute later has half its minute left. A device that
/// heats in the hand acts a step sooner than it reads, by as many steps as its front end gives.
package struct HeatSteps: Equatable, Sendable {
  /// How long the reading stays below the step held before the step comes down one level, and between two levels.
  /// Unmeasured: long enough that a reading hovering at a boundary changes nothing.
  package static let stepDown = Duration.seconds(60)

  /// The step held.
  package private(set) var held = Heat.cool
  // The last reading, as the device acts on it.
  private var reading = Heat.cool
  // When the reading fell below the step held, or the last step down was taken, which the minute counts from.
  private var coolingSince: Duration?
  // Since when nobody watches the device, until its next reading.
  private var unwatchedSince: Duration?
  private let ahead: Int

  /// When the next step down is due, on the clock the readings are timed on; nil while the reading is the step held.
  package var nextStepDown: Duration? {
    coolingSince.map { $0 + Self.stepDown }
  }

  /// Creates the steps of a cool device.
  ///
  /// - Parameter ahead: How many steps sooner than its readings the device acts.
  package init(ahead: Int) {
    self.ahead = ahead
  }

  /// The device says how warm it is.
  ///
  /// - Parameters:
  ///   - heat: Its reading.
  ///   - now: When, on the stage's clock.
  package mutating func read(_ heat: Heat, at now: Duration) {
    let since = unwatchedSince ?? now
    unwatchedSince = nil
    settle(at: since)
    reading = heat.hotter(by: ahead)
    if reading >= held {
      held = reading
      coolingSince = nil
    } else if coolingSince == nil {
      coolingSince = since
    }
    settle(at: now)
  }

  /// Nobody watches the device from now until its next reading; told again before that reading, the first time stands.
  ///
  /// - Parameter now: When, on the stage's clock.
  package mutating func unwatched(at now: Duration) {
    unwatchedSince = unwatchedSince ?? now
  }

  /// Time passed: every step down that is due by now is taken.
  ///
  /// - Parameter now: When, on the stage's clock.
  package mutating func settle(at now: Duration) {
    while let due = nextStepDown, now >= due {
      held = held.cooler
      coolingSince = held > reading ? due : nil
    }
  }
}
