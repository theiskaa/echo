@testable import EchoFront

extension VisitState {
  /// A visit just opened to a Mac.
  ///
  /// - Parameter mac: The Mac.
  /// - Returns: Its state.
  static func open(to mac: VisitOpened = .sample()) -> VisitState {
    var state = VisitState()
    state.open(mac, showsStats: false)
    return state
  }

  /// The serial of the visit under way.
  var serial: Int? {
    opened?.serial
  }
}
