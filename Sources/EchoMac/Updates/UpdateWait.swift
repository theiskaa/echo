/// What a staged update waits for before it installs, which its card says.
enum UpdateWait: Equatable {
  /// A session open here or from here to end.
  case sessions
  /// Sharing to be done with what it still holds, though no session runs: a viewer that may come back, a Mac stopped
  /// still to be told, or a transfer held for its viewer.
  case sharing
  /// Nobody to use this shared Mac for a while (``SelfUpdateRule``).
  case unused
  /// The person to be back at this Mac.
  case person
}
