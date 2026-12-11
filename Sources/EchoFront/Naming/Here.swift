/// The device the person is at, which a sentence naming it says whole: "this Mac", "this iPad" or "this iPhone". Each
/// front end gives its own.
package enum Here: Equatable, Sendable {
  /// A Mac.
  case mac
  /// An iPad.
  case iPad
  /// An iPhone, a Duo among them.
  case iPhone
}
