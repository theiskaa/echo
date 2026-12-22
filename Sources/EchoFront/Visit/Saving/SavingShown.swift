import EchoWire

/// What a device saves while it shows a Mac, as the visit shows it: why, each step that holds, and whether the person
/// lets it save. Each front end gives one with its facts; a Mac's has no note on the picture.
package struct SavingShown: Equatable, Sendable {
  /// The note at the picture's foot, where the picture is slower for the device's sake.
  package enum Note: Equatable, Sendable {
    /// The device is warm, said only where the person turned saving off and the picture is slower all the same.
    case warm
    /// The device is hot.
    case hot
  }

  /// Why it saves; nil while it saves nothing a person can feel.
  package var reason: SavingReason?
  /// The most new pictures a second the Mac is asked for.
  package var cap: FrameCap
  /// The same once the device cools: under 60 where a mode the person chose holds too.
  package var cooledCap: FrameCap
  /// Whether the screen may sleep sooner than it does for a still picture otherwise.
  package var sleepsSooner: Bool
  /// Whether the person lets the device save: Save Energy.
  package var saveEnergy: Bool
  /// The note the picture carries, if any.
  package var note: Note?

  /// Creates what the visit shows.
  ///
  /// - Parameters:
  ///   - reason: Why it saves; nil while it saves nothing a person can feel.
  ///   - cap: The most new pictures a second the Mac is asked for.
  ///   - cooledCap: The same once the device cools.
  ///   - sleepsSooner: Whether the screen may sleep sooner.
  ///   - saveEnergy: Whether the person lets the device save.
  ///   - note: The note the picture carries, if any.
  package init(
    reason: SavingReason?,
    cap: FrameCap,
    cooledCap: FrameCap = .sixty,
    sleepsSooner: Bool,
    saveEnergy: Bool,
    note: Note? = nil
  ) {
    self.reason = reason
    self.cap = cap
    self.cooledCap = cooledCap
    self.sleepsSooner = sleepsSooner
    self.saveEnergy = saveEnergy
    self.note = note
  }
}
