/// Whether Echo may use the camera, as the system says.
nonisolated enum CameraAccess: Equatable, Sendable {
  /// The person hasn't been asked yet: Scan asks.
  case notAsked
  /// The person allowed it.
  case allowed
  /// The person said no, which they can change in the system's Settings.
  case denied
  /// The device doesn't let its camera be used, as under Screen Time or on a managed device; the person can't change
  /// it for Echo.
  case restricted
}
