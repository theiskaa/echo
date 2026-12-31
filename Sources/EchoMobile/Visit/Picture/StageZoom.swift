/// The zoom under way on the stage, with all that goes with it while it is under way and at no other time. Pure.
nonisolated enum StageZoom {
  /// None: the picture rests as it is laid out.
  case idle
  /// Fingers or a trackpad move it, and the picture follows them.
  case following(StageFollow)
  /// Let go, or asked for, it settles onto where it comes to rest.
  case settling(StageSettle)

  /// Whether no zoom is under way.
  var isIdle: Bool {
    if case .idle = self {
      return true
    }
    return false
  }

  /// The settle under way; nil for none.
  var settle: StageSettle? {
    if case .settling(let settle) = self {
      return settle
    }
    return nil
  }
}
