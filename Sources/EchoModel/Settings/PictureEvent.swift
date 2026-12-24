/// What the person turns on or off of how a Mac's picture shows, on the Picture page of the Mac's Settings or the
/// first page of iOS's, which each front end routes to where it is kept.
public enum PictureEvent: Equatable, Sendable {
  /// Whether the stats show over the picture at first.
  case showStats(Bool)
  /// Whether Echo saves energy while Low Power Mode or Low Data Mode is on.
  case saveEnergy(Bool)
}
