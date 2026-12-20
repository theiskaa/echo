import EchoModel

/// The device the person is at, which a sentence naming it says whole: "this Mac", "this iPad" or "this iPhone". Each
/// front end gives its own.
package enum Here: Equatable, Sendable {
  /// A Mac.
  case mac
  /// An iPad.
  case iPad
  /// An iPhone, a Duo among them.
  case iPhone

  /// The device's own icon where it is no Mac, which no Mac's icon is picked for; nil on a Mac, which picks its own.
  package var ownIcon: MacIcon? {
    switch self {
    case .mac: nil
    case .iPad: .iPad
    case .iPhone: .iPhone
    }
  }
}
