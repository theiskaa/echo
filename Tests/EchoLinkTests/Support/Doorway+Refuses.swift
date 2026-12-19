import Synchronization

@testable import EchoLink

extension Doorway {
  /// Whether a key not paired from `address` is turned away at once now. One that isn't is let in straight away, which
  /// costs its address nothing; while the room is full it would turn away another, so ask with room to spare.
  ///
  /// - Parameter address: The address.
  /// - Returns: Whether it has no place left.
  func refuses(_ address: DoorAddress) -> Bool {
    let refused = Atomic(false)
    let ticket = enter(from: address) { refused.store(true, ordering: .relaxed) }
    letIn(ticket)
    return refused.load(ordering: .relaxed)
  }
}
