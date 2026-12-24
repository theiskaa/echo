/// What the pair page offers under adding a Mac: sharing this one, and the code an iPhone or iPad scans to pair.
public struct PairAlsoState: Equatable, Sendable {
  /// "You can also".
  public var heading: String
  /// The switch that shares this Mac.
  public var share: SwitchRowState
  /// The row that shows the code, turning sharing on first where it is off.
  public var code: PairCodeRowState

  /// Creates the group.
  public init(heading: String, share: SwitchRowState, code: PairCodeRowState) {
    self.heading = heading
    self.share = share
    self.code = code
  }
}
