/// What one press of Sound carries across a change of profile: the asks and the setups a change replaced, and how many
/// times the device's output had gone away as the person pressed. The Mac stopping one of those asks, the output of
/// one of those setups ending, as headphones taken out, or the output going away since the press, while no speaker of
/// the press was open to hear of it, stops the press, so the newer ask a change of network made is never heard in its
/// place. It goes with the press, so nothing of an earlier press ends a later state.
struct SoundPress: Equatable {
  private var replaced: ClosedRange<UInt32>?
  private var movedFrom: Set<UInt32> = []
  private let lossesAtPress: UInt64

  /// The person pressed.
  ///
  /// - Parameter losses: How many times the device's output had gone away by then.
  init(losses: UInt64) {
    lossesAtPress = losses
  }

  /// A change of profile replaced every ask of the press up to `newest`, and the setups `epochs`.
  ///
  /// - Parameters:
  ///   - newest: The newest ask it replaced.
  ///   - epochs: The setups it replaced.
  mutating func moved(from newest: UInt32, setups epochs: [UInt32]) {
    replaced = (replaced?.lowerBound ?? newest)...newest
    movedFrom.formUnion(epochs)
  }

  /// Whether a change of profile replaced this ask.
  ///
  /// - Parameter request: The ask.
  /// - Returns: Whether it did.
  func replaced(_ request: UInt32) -> Bool {
    replaced?.contains(request) == true
  }

  /// Whether a change of profile replaced this setup.
  ///
  /// - Parameter epoch: The setup's epoch.
  /// - Returns: Whether it did.
  func movedFrom(_ epoch: UInt32) -> Bool {
    movedFrom.contains(epoch)
  }

  /// Whether the device's output went away since the press.
  ///
  /// - Parameter losses: How many times it has gone away now.
  /// - Returns: Whether it did.
  func lost(by losses: UInt64) -> Bool {
    losses > lossesAtPress
  }
}
