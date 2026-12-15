/// The keys row's keys card by card, as the row would stand at the picture's foot: the left card's, the middle's, the
/// shortcut keys More swaps into the middle, and the right side's, which is all its layout needs to say where its cards
/// stand at a width (``KeyRowFit``).
public struct KeyRowCards: Equatable, Sendable {
  /// The left card's keys, which stay at the row's leading end.
  public var left: [KeyRowKey]
  /// The middle's keys, in the person's order, which scroll where they don't fit.
  public var middle: [KeyRowKey]
  /// The right side's keys: More, the tools' card's and the on-screen keyboard's (``KeyRowState/right``).
  public var right: [KeyRowKey]
  /// The shortcut keys, which More swaps into the middle in place of the person's keys.
  public var shortcuts: [KeyRowKey]

  /// Creates the cards.
  ///
  /// - Parameters:
  ///   - left: The left card's keys.
  ///   - middle: The middle's keys, in order.
  ///   - right: The right side's keys.
  ///   - shortcuts: The shortcut keys, in order.
  public init(left: [KeyRowKey], middle: [KeyRowKey], right: [KeyRowKey], shortcuts: [KeyRowKey] = []) {
    self.left = left
    self.middle = middle
    self.right = right
    self.shortcuts = shortcuts
  }
}
