/// The oldest build a viewer of this one must still work with, as a test plays it: one from before pairing by a
/// scanned code. It ended a session on any kind it didn't read.
public enum OlderBuild {
  /// The control kinds it reads: all but pair invite, invite spent, tailnet wanted, tailnet Macs, key repeat and key
  /// repeat wanted.
  public static let controlKinds = Set<UInt8>(1...15)
    .union(18...24)
    .union([32])
  /// The input kinds it reads: all this build sends.
  public static let inputKinds = Set<UInt8>(1...9)
    .union([32])
}
