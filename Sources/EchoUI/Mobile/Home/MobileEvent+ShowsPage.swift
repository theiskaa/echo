import EchoModel

extension MobileEvent {
  /// Whether it brings a page, a visit or the camera that starts one from the home's list, so a list over a page has
  /// done its work.
  var showsPage: Bool {
    switch self {
    case .main(.open), .main(.select), .openControlling, .openWatching, .showVisit, .macPage, .scan: true
    default: false
    }
  }
}
