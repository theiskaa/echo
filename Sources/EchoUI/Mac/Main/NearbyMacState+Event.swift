extension NearbyMacState {
  /// What Pair sends: what Open on the Mac's page sends, which asks that Mac to allow this one.
  var event: MainWindowEvent {
    .main(.open(id: id))
  }
}
