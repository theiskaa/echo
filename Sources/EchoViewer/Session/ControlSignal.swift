import EchoWire

/// What the shared Mac tells a viewer that controls it, beside the picture: its pointer's shape, for a viewer that
/// draws the pointer itself, and a system action it couldn't carry out.
public enum ControlSignal: Equatable, Sendable {
  /// The pointer's shape there now.
  case pointerShape(PointerShape)
  /// A system action asked for that couldn't be carried out there, so nothing was posted.
  case actionOff(SystemAction)
}
