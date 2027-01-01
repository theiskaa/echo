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

  /// Whether the picture shows smaller than the glass it fills, as a pinch asks out of full screen, or is on its way
  /// back from there: the only time any of that glass is bare.
  var isSmaller: Bool {
    switch self {
    case .idle: false
    case .following(let follow): follow.isSmaller
    case .settling(let settle): settle.isSmaller
    }
  }

  /// The settle under way; nil for none.
  var settle: StageSettle? {
    if case .settling(let settle) = self {
      return settle
    }
    return nil
  }
}
