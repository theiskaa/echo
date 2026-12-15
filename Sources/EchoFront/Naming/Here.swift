import EchoUI

/// The device the person is at, which a sentence naming it says whole: "this Mac", "this iPad" or "this iPhone". Each
/// front end gives its own.
package enum Here: Equatable, Sendable {
  /// A Mac.
  case mac
  /// An iPad.
  case iPad
  /// An iPhone, a Duo among them.
  case iPhone

  /// Whether files brought from the other Mac can be kept here: on a Mac; an iPad or an iPhone has no place for them
  /// yet, so files offered there are only told of, and the Mac's offer is left for another device to take. A picture
  /// still comes, as it goes on the clipboard.
  package var keepsFiles: Bool {
    self == .mac
  }

  /// The device's own icon where it is no Mac, which no Mac's icon is picked for; nil on a Mac, which picks its own.
  package var ownIcon: MacIcon? {
    switch self {
    case .mac: nil
    case .iPad: .iPad
    case .iPhone: .iPhone
    }
  }
}
