/// The keys row's keys card by card, as the row would stand at the picture's foot: the left card's, the middle's and
/// the right card's, which is all its layout needs to say where its cards stand at a width (``KeyRowFit``).
public struct KeyRowCards: Equatable, Sendable {
  /// The left card's keys, which stay at the row's leading end.
  public var left: [KeyRowKey]
  /// The middle's keys, in the person's order, which scroll where they don't fit.
  public var middle: [KeyRowKey]
  /// The right card's keys, which stay at the row's trailing end.
  public var right: [KeyRowKey]

  /// Creates the cards.
  ///
  /// - Parameters:
  ///   - left: The left card's keys.
  ///   - middle: The middle's keys, in order.
  ///   - right: The right card's keys.
  public init(left: [KeyRowKey], middle: [KeyRowKey], right: [KeyRowKey]) {
    self.left = left
    self.middle = middle
    self.right = right
  }
}
