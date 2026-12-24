import EchoWire

/// What Echo does to save while a Mac shows, as ``SavingRule`` says: the most new pictures a second it asks the Mac
/// for, how long a still picture keeps the screen lit, why, and the note the picture carries.
package struct Saving: Equatable, Sendable {
  /// The most new pictures a second the Mac is asked for; 60 is no cap.
  package var cap: FrameCap
  /// The same once the device cools, which only a mode the person chose holds down.
  package var cooledCap: FrameCap
  /// How long a still picture keeps the screen lit; nil where Echo doesn't keep it lit, as on a Mac.
  package var quietAfter: Duration?
  /// Why it saves, the strongest reason; nil while it saves nothing a person can feel.
  package var reason: SavingReason?
  /// The note at the picture's foot, where the picture is slower for the device's sake.
  package var note: SavingShown.Note?
  /// The facts and the steps in one line, for the log.
  package var logLine: String

  /// What a visit shows of it.
  ///
  /// - Parameters:
  ///   - saveEnergy: Whether the person lets Echo save.
  ///   - usualQuiet: How long a still picture keeps the screen lit while nothing is saved; nil where Echo doesn't keep
  ///     it lit, and it never sleeps sooner.
  /// - Returns: Why it saves, each step that holds, and the note.
  package func shown(saveEnergy: Bool, usualQuiet: Duration?) -> SavingShown {
    let sleepsSooner = quietAfter.flatMap { after in usualQuiet.map { after < $0 } } ?? false
    return SavingShown(
      reason: reason,
      cap: cap,
      cooledCap: cooledCap,
      sleepsSooner: sleepsSooner,
      saveEnergy: saveEnergy,
      note: note
    )
  }
}
