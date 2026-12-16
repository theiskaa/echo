/// The oldest build a version 4 viewer had to work with, as a test plays it: one from before pairing by a scanned code,
/// which ended a session on any kind it didn't read. Version 5 reads every kind, but a viewer still sends a later kind
/// only to a Mac that said it reads it, and these tests keep that rule checked.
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
