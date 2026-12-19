extension NearbyNoteAction {
  /// What pressing the link sends from the main window.
  var event: MainWindowEvent {
    switch kind {
    case .lookAgain: .main(.lookAgain)
    case .openSetup: .panel(.openSetup)
    }
  }
}
