extension MacPermissionState {
  /// What its tile is drawn as.
  var tile: IntroductionTile.Look {
    if case .on = standing { .done } else { .plain }
  }

  /// Whether its turn hasn't come, which draws it quieter.
  var isWaiting: Bool {
    if case .next = standing { true } else { false }
  }
}
