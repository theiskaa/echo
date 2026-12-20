import EchoLink

extension PairingCode {
  /// The six digits as two groups of three, "471 905", easier to compare at a glance.
  package var grouped: String {
    "\(digits.prefix(3)) \(digits.suffix(3))"
  }
}
