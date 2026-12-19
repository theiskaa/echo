/// What one press of Sound carries across a change of profile: the asks and the setups a change replaced, and the
/// output the person pressed on. The Mac stopping one of those asks, the output of one of those setups ending, as
/// headphones taken out, or the output pressed on going away, while no speaker of the press was open to hear of it,
/// stops the press, so the newer ask a change of network made is never heard in its place. It goes with the press, so
/// nothing of an earlier press ends a later state.
struct SoundPress: Equatable {
  private var replaced: ClosedRange<UInt32>?
  private var movedFrom: Set<UInt32> = []
  /// The output the press plays on: the one the person pressed on, until its speaker followed a new one.
  private(set) var mark: OutputMark

  /// The person pressed.
  ///
  /// - Parameter mark: The output as it stood then.
  init(on mark: OutputMark) {
    self.mark = mark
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

  /// The press's speaker went on to a new output, the one before still there: the press plays on it from now.
  ///
  /// - Parameter mark: The new output.
  mutating func moved(to mark: OutputMark) {
    self.mark = mark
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
}
