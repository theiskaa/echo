/// What the person turns on or off on Settings' Picture page, which each front end routes to where it is kept.
public enum PictureEvent: Equatable, Sendable {
  /// Whether the stats show over the picture at first.
  case showStats(Bool)
  /// Whether Echo saves energy while Low Power Mode or Low Data Mode is on.
  case saveEnergy(Bool)
}
