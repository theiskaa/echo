/// How a finger points on the picture of a Mac the person controls.
nonisolated enum TouchMode: String, Equatable, Sendable {
  /// A tap clicks where it lands: the finger is the pointer.
  case touch
  /// One finger moves a pointer drawn on the picture, as on a laptop's trackpad, and a tap clicks where it is.
  case trackpad
}
