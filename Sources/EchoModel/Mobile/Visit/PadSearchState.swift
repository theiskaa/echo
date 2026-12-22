/// What the pad under an iOS picture says while Echo looks for a Mac whose link dropped, once that has lasted: for
/// which, and after a while what to check, whose room is kept from the start so the words before it never move.
public struct PadSearchState: Equatable, Sendable {
  /// "Looking for Studio".
  public var title: String
  /// What to check, and how long Echo keeps trying.
  public var detail: String
  /// Whether ``detail`` shows yet.
  public var showsDetail: Bool

  /// Creates the state.
  public init(title: String, detail: String, showsDetail: Bool) {
    self.title = title
    self.detail = detail
    self.showsDetail = showsDetail
  }
}
