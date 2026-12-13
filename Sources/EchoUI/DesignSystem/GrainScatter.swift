/// Shares from 0 to 1 scattered evenly and the same every time, for a grain that never shimmers as it is drawn again:
/// a counter stepped by the golden ratio and mixed, as SplitMix64 does.
enum GrainScatter {
  // The step between seeds: the golden ratio's share of 2 to the 64.
  private static let step: UInt64 = 0x9E37_79B9_7F4A_7C15
  // The mix's two multipliers and three shifts.
  private static let first: UInt64 = 0xBF58_476D_1CE4_E5B9
  private static let second: UInt64 = 0x94D0_49BB_1331_11EB
  private static let shifts: (UInt64, UInt64, UInt64) = (30, 27, 31)
  // The bits a share is made of: as many as a Double holds exactly.
  private static let bits: UInt64 = 53

  /// `count` shares from 0 to 1.
  ///
  /// - Parameter count: How many.
  /// - Returns: The shares, the same for the same count every time.
  static func shares(_ count: Int) -> [Double] {
    var seed = step
    let indices = 0..<count
    return indices.map { _ in
      seed = seed &+ step
      var mixed = (seed ^ (seed >> shifts.0)) &* first
      mixed = (mixed ^ (mixed >> shifts.1)) &* second
      mixed ^= mixed >> shifts.2
      return Double(mixed >> (UInt64(UInt64.bitWidth) - bits)) / Double(UInt64(1) << bits)
    }
  }
}
