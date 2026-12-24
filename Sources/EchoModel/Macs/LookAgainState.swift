/// The button that looks for the Macs again: in Open's place on the page of a Mac that can't be opened now, and on the
/// pair page.
public struct LookAgainState: Equatable, Sendable {
  /// "Look Again", or "Looking…" while a look is under way.
  public var title: String
  /// Whether a look is under way: it says so, and can't be pressed.
  public var isLooking: Bool
  /// Whether it is the page's one thing to do, filled with the accent; never while a look is under way, when nothing
  /// is.
  public var isMain: Bool

  /// Creates the button.
  public init(title: String, isLooking: Bool, isMain: Bool = false) {
    self.title = title
    self.isLooking = isLooking
    self.isMain = isMain
  }

  /// What pressing it does; nil while a look is under way.
  package var press: MainEvent? {
    isLooking ? nil : .lookAgain
  }
}
