import SwiftUI

/// The keys fingers hold on the rails beside a sideways picture, and how many times something else on them was used:
/// kept apart from the rails' own state, for their rest alone to read (``RailRest``), so a key's press draws no rail
/// again.
@MainActor
@Observable
final class RailUse {
  /// The keys fingers hold, the arrows' joystick too.
  var held: Set<KeyRowKey> = []
  /// How many times a button on them was used, or a key by Switch Control or a keyboard.
  var uses = 0

  /// Notes what a key did: held from its landing to its lift, and used where Switch Control or a keyboard pressed it,
  /// or its commands were asked for.
  ///
  /// - Parameter event: What it did.
  func note(_ event: KeyRowEvent) {
    switch event {
    case .press(let key), .landed(let key): held.insert(key)
    case .lift(let key), .cancel(let key): held.remove(key)
    case .activate, .showCommands: uses += 1
    default: break
    }
  }
}
