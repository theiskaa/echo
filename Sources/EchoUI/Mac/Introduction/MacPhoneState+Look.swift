extension MacPhoneState {
  /// What its tile is drawn as.
  var tile: IntroductionTile.Look {
    joined == nil ? .plain : .done
  }
}
