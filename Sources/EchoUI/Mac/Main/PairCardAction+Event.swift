extension PairCardAction {
  /// What pressing the button sends from the main window.
  var event: MainWindowEvent {
    switch kind {
    case .showCode: .panel(.pairCode)
    case .turnOn: .panel(.share(true))
    }
  }
}
