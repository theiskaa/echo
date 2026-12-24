import Foundation

/// What to do on the Mac where no look found it: a card under the row that goes on looking.
public struct FindingHelpState: Equatable, Sendable {
  /// "Not showing up?".
  public var title: String
  /// What to do on the Mac, a step each.
  public var steps: [AttributedString]
  /// Where to get Echo for a Mac without it.
  public var get: String

  /// Creates the card.
  public init(title: String, steps: [AttributedString], get: String) {
    self.title = title
    self.steps = steps
    self.get = get
  }
}
