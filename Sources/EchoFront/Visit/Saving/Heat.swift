import Foundation

/// How warm the device is, coolest first: the system's four thermal states, read once at the edge, so the rules can
/// compare them and never meet one the system adds later. Echo acts from ``warm``.
package enum Heat: Int, Comparable, Sendable {
  /// The system's nominal.
  case cool
  /// The system's fair: warmer than usual, with nothing to do about it yet.
  case fair
  /// The system's serious.
  case warm
  /// The system's critical.
  case hot

  /// The system's reading; a state it adds later counts as the hottest known, so Echo saves rather than not.
  ///
  /// - Parameter state: The system's thermal state.
  package init(_ state: ProcessInfo.ThermalState) {
    switch state {
    case .nominal: self = .cool
    case .fair: self = .fair
    case .serious: self = .warm
    case .critical: self = .hot
    @unknown default: self = .hot
    }
  }

  /// The heat this many steps hotter, at most the hottest.
  ///
  /// - Parameter steps: How many steps.
  /// - Returns: The hotter heat.
  package func hotter(by steps: Int) -> Heat {
    Heat(rawValue: rawValue + steps) ?? .hot
  }

  /// The step below; the coolest stays.
  package var cooler: Heat {
    Heat(rawValue: rawValue - 1) ?? .cool
  }

  /// Whether `left` is cooler.
  package static func < (left: Heat, right: Heat) -> Bool {
    left.rawValue < right.rawValue
  }
}
