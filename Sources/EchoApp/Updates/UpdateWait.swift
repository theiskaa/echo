/// What a staged update waits for before it installs, which its card says.
enum UpdateWait: Equatable {
  /// A session open here or from here to end, or sharing to let its last one go.
  case sessions
  /// Nobody to use this shared Mac for a while (``SelfUpdateRule``).
  case unused
  /// The person to be back at this Mac.
  case person
}
