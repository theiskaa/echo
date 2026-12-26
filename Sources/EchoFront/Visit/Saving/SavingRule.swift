import EchoViewer
import EchoWire

/// What the device's signals ask of a visit. Each lever takes the strongest step any signal asks, and the reason is
/// the strongest one: hot, then warm, then Low Power Mode, then Low Data Mode.
///
/// A warm device asks the Mac for at most 30 new pictures a second, and a hot one for 15, and no longer keeps its
/// screen lit for them: the backlight warms it too, and a Mac that never stops changing would keep it lit, and hot, for
/// good. Its own idle timer counts then, from the person's last touch. In Low Power Mode it asks for at most 30 and
/// keeps the screen lit only as long as the device's own Low Power Mode would; in Low Data Mode it asks for at most
/// 30. A metered network alone changes nothing a person feels.
///
/// With Save Energy off, Low Power Mode and Low Data Mode change nothing and the screen keeps its usual time. Heat
/// still caps, as the system slows a hot device anyway and the cap is what keeps it from getting hotter, and from
/// warm the picture's note says why. A device whose screen Echo doesn't keep lit, as a Mac's, which the system keeps
/// awake while the picture shows, gives no quiet times, and its screen never sleeps sooner.
///
/// The caps are unmeasured: what each saves, and what it costs a typed letter. At 30 the device decodes and draws half
/// the frames of a moving screen.
package enum SavingRule {
  /// How long the picture keeps a hot device's screen lit: not at all, whatever changes in it.
  package static let hotQuietAfter = Duration.zero
  /// The most new pictures a second the Mac is asked for while nothing is saved: as many as it captures.
  package static let usualCap = FrameCap.sixty
  /// The most new pictures a second the Mac is asked for in Low Power Mode and in Low Data Mode.
  package static let modeCap = FrameCap.thirty

  /// What Echo saves now.
  ///
  /// - Parameters:
  ///   - facts: What the device says of itself, and whether the person lets Echo save.
  ///   - heat: The heat step held (``HeatSteps``).
  ///   - quiet: How long the device's screen stays lit for a still picture; nil where Echo doesn't keep it lit.
  /// - Returns: The steps to take.
  package static func saving(_ facts: SavingFacts, heat: Heat, quiet: ScreenQuiet?) -> Saving {
    let asked = facts.saveEnergy
    let inMode = asked && (facts.lowPowerMode || facts.lowDataMode)
    let cooledCap = inMode ? modeCap : usualCap
    let cap: FrameCap =
      switch heat {
      case .hot: .fifteen
      case .warm: .thirty
      case .fair, .cool: cooledCap
      }
    let lit = quiet.map { quiet in
      var lit = quiet.usual
      if asked, facts.lowPowerMode {
        lit = min(lit, quiet.lowPower)
      }
      if asked, heat == .hot {
        lit = min(lit, hotQuietAfter)
      }
      return lit
    }
    let reason = strongestReason(facts, heat: heat)
    let note: SavingShown.Note? =
      switch heat {
      case .hot: .hot
      case .warm: asked ? nil : .warm
      case .fair, .cool: nil
      }
    return Saving(
      cap: cap,
      cooledCap: cooledCap,
      quietAfter: lit,
      reason: reason,
      note: note,
      logLine: line(facts, heat: heat, cap: cap, quiet: lit, reason: reason)
    )
  }

  /// What the device's network asks of the sound, beside what it saves: the profile follows a metered network
  /// whatever the person chose, and Low Data Mode only while they let Echo save. Told to a visit as it changes, also
  /// while what Echo saves stays the same.
  ///
  /// - Parameter facts: What the device says of itself, and whether the person lets Echo save.
  /// - Returns: The network the sound is asked for.
  package static func soundNetwork(_ facts: SavingFacts) -> SoundNetwork {
    SoundNetwork(metered: facts.metered, lowData: facts.saveEnergy && facts.lowDataMode)
  }

  // The strongest reason that holds; a mode counts only while the person lets Echo save for it.
  private static func strongestReason(_ facts: SavingFacts, heat: Heat) -> SavingReason? {
    switch heat {
    case .hot:
      .hot
    case .warm:
      .warm
    case .fair, .cool:
      if !facts.saveEnergy {
        nil
      } else if facts.lowPowerMode {
        .lowPowerMode
      } else if facts.lowDataMode {
        .lowDataMode
      } else {
        nil
      }
    }
  }

  // The steps, then the facts they come from.
  private static func line(
    _ facts: SavingFacts,
    heat: Heat,
    cap: FrameCap,
    quiet: Duration?,
    reason: SavingReason?
  ) -> String {
    let screen =
      quiet.map { "the screen sleeps \($0.components.seconds) s after" } ?? "the screen as the system keeps it"
    let steps = "at most \(cap.rawValue) pictures a second, \(screen)"
    let why = reason.map { "for \($0)" } ?? "for nothing"
    // A device that doesn't say whether it is on power, as a Mac, is said to be on neither.
    let device = [
      "heat \(facts.heat) held at \(heat)",
      "Low Power Mode \(facts.lowPowerMode ? "on" : "off")",
      facts.onPower.map { $0 ? "on power" : "on battery" },
      facts.metered ? "metered" : "unmetered",
      "Low Data Mode \(facts.lowDataMode ? "on" : "off")",
      "Save Energy \(facts.saveEnergy ? "on" : "off")",
    ]
    .compactMap(\.self)
    return "\(steps), \(why); \(device.joined(separator: ", "))"
  }
}
