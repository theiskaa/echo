/// The device the person is at, which a sentence naming it says whole: "this Mac" or "this iPad". Each front end gives
/// its own.
package enum Here: Equatable, Sendable {
  /// A Mac.
  case mac
  /// An iPad.
  case iPad
}
