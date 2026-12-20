import AppKit

/// What a copy an update opened takes over with.
struct Handoff {
  /// The install's handshake, which the copy registered with.
  let handshake: UpdateHandshake
  /// The copies it replaces, as they ran when it registered.
  let outgoing: [NSRunningApplication]
}
