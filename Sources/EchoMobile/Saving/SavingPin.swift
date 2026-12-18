#if DEBUG
  import EchoFront
  import Foundation

  /// A debug build launched to hold one saving step whatever the device says, so what each step saves can be
  /// measured with the step held: `-saving off` saves nothing, `-saving cap30` holds a warm device's cap of 30, and
  /// `-saving cap15` a hot device's cap of 15 with its note. Read from the launch's arguments
  /// (``MobileConfiguration``).
  enum SavingPin: String {
    /// Nothing is saved.
    case off
    /// A warm device's step.
    case cap30
    /// A hot device's step.
    case cap15

    /// The pin a launch's arguments ask for.
    ///
    /// - Parameter arguments: The launch's arguments, by name; nil when they name no step.
    init?(arguments: [String: Any]) {
      guard let step = arguments["saving"] as? String else {
        return nil
      }
      self.init(rawValue: step)
    }

    /// Signals that say the pinned step once, and nothing of the device after.
    var signals: DeviceSignals {
      var facts = SavingFacts()
      facts.heat =
        switch self {
        case .off: .cool
        case .cap30: .warm
        case .cap15: .hot
        }
      return DeviceSignals {
        AsyncStream { readings in
          readings.yield(facts)
          readings.finish()
        }
      }
    }
  }
#endif
