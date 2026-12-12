import EchoLink
import EchoTestSupport
import EchoViewer

@testable import EchoFront

extension RecordedFront {
  /// A front end for Home, paired with `paired`, whose dials find `dials` in turn.
  ///
  /// - Parameters:
  ///   - paired: The Macs Home is paired with.
  ///   - dials: What each dial finds, in turn.
  /// - Returns: The front end.
  /// - Throws: When a Mac can't be remembered.
  static func home(paired: [PairedMac] = [], dials: [Result<Link, LinkError>]) async throws -> RecordedFront {
    let (identity, store) = try await identityAndStore(paired: paired)
    return RecordedFront(identity: identity, store: store, dials: dials)
  }

  /// A front end for Home, paired with `paired`, whose dials go as `dial` says.
  ///
  /// - Parameters:
  ///   - paired: The Macs Home is paired with.
  ///   - dial: How each dial goes.
  /// - Returns: The front end.
  /// - Throws: When a Mac can't be remembered.
  static func home(paired: [PairedMac] = [], dial: @escaping ViewerSession.Dial) async throws -> RecordedFront {
    let (identity, store) = try await identityAndStore(paired: paired)
    return RecordedFront(identity: identity, store: store, dial: dial)
  }

  private static func identityAndStore(paired: [PairedMac]) async throws -> (Identity, PairedMacsStore) {
    let identity = Identity.sample("Home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    for mac in paired {
      try await store.remember(mac)
    }
    return (identity, store)
  }
}
