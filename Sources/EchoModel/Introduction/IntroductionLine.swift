/// A line with a quieter one under it: a choice's words, a card's, or what stands where a list has no row.
public struct IntroductionLine: Equatable, Sendable {
  /// The line.
  public var title: String
  /// The quieter line under it.
  public var detail: String

  /// Creates the lines.
  public init(title: String, detail: String) {
    self.title = title
    self.detail = detail
  }
}
