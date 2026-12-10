import EchoFront
import EchoWire

/// What the device's signals ask of a visit. Each lever takes the strongest step any signal asks, and the reason is
/// the strongest one: hot, then warm, then Low Power Mode, then Low Data Mode.
///
/// A warm device asks the Mac for at most 30 new pictures a second, and a hot one for 15 and lets its screen sleep a
/// minute after the Mac's last change, as the backlight warms it too. In Low Power Mode it asks for at most 30 and
/// keeps the screen lit only as long as the device's own Low Power Mode would; in Low Data Mode it asks for at most
/// 30. A metered network alone changes nothing a person feels.
///
/// With Save Energy off, Low Power Mode and Low Data Mode change nothing and the screen keeps its usual time. Heat
/// still caps, as the system slows a hot device anyway and the cap is what keeps it from getting hotter, and from
/// warm the picture's note says why.
///
/// The caps and the hot screen's minute are starting values: what each saves, and what it costs a typed letter, are
/// not measured on a device yet. At 30 the device decodes and draws half the frames of a moving screen.
nonisolated enum SavingRule {
  /// How long a still picture keeps a hot device's screen lit.
  static let hotQuietAfter = Duration.seconds(60)
  /// The most new pictures a second the Mac is asked for in Low Power Mode and in Low Data Mode.
  static let modeCap = FrameCap.thirty

  /// What Echo saves now.
  ///
  /// - Parameters:
  ///   - facts: What the device says of itself, and whether the person lets Echo save.
  ///   - heat: The heat step held (``HeatSteps``).
  ///   - kind: The device, for how long its screen stays lit.
  /// - Returns: The steps to take.
  static func saving(_ facts: SavingFacts, heat: Heat, kind: DeviceKind) -> Saving {
    let asked = facts.saveEnergy
    let inMode = asked && (facts.lowPowerMode || facts.lowDataMode)
    let cap: FrameCap =
      switch heat {
      case .hot: .fifteen
      case .warm: .thirty
      case .fair, .cool: inMode ? modeCap : .sixty
      }
    var quiet = kind.quietAfter
    if asked, facts.lowPowerMode {
      quiet = min(quiet, kind.lowPowerQuietAfter)
    }
    if asked, heat == .hot {
      quiet = min(quiet, hotQuietAfter)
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
      quietAfter: quiet,
      reason: reason,
      note: note,
      logLine: line(facts, heat: heat, cap: cap, quiet: quiet, reason: reason)
    )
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
    quiet: Duration,
    reason: SavingReason?
  ) -> String {
    let steps = "at most \(cap.rawValue) pictures a second, the screen sleeps \(quiet.components.seconds) s after"
    let why = reason.map { "for \($0)" } ?? "for nothing"
    let device = [
      "heat \(facts.heat) held at \(heat)",
      "Low Power Mode \(facts.lowPowerMode ? "on" : "off")",
      facts.onPower ? "on power" : "on battery",
      facts.metered ? "metered" : "unmetered",
      "Low Data Mode \(facts.lowDataMode ? "on" : "off")",
      "Save Energy \(facts.saveEnergy ? "on" : "off")",
    ]
    return "\(steps), \(why); \(device.joined(separator: ", "))"
  }
}
