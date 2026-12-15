#if DEBUG
  import EchoFront
  import Foundation

  /// A debug build launched to hold one saving step whatever the device says, so what each step saves can be
  /// measured with the step held: `-saving off` saves nothing, `-saving cap30` holds a warm device's cap of 30, and
  /// `-saving cap15` a hot device's cap of 15 with its note. Read once from the launch's arguments alone, so nothing
  /// kept in the defaults can pin a step.
  enum SavingPin: String {
    /// Nothing is saved.
    case off
    /// A warm device's step.
    case cap30
    /// A hot device's step.
    case cap15

    /// The launch's pin, if it asked for one.
    static let current: SavingPin? = {
      let arguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
      return (arguments["saving"] as? String)
        .flatMap(SavingPin.init(rawValue:))
    }()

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
