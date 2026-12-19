/// The kind of device a viewer is, as its hello says, so the shared Mac names and draws it by what it is rather than
/// by guessing from its name.
public enum ViewerKind: UInt8, Sendable, CaseIterable, Codable {
  /// A Mac.
  case mac = 1
  /// An iPhone.
  case iPhone = 2
  /// An iPad.
  case iPad = 3
}
