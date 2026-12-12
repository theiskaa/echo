import EchoLink
import EchoViewer
import EchoWire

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

extension Watching {
  /// What a session shows of a Mac whose one display draws.
  ///
  /// - Parameters:
  ///   - drawn: Whether its picture drew.
  ///   - key: The key that let this device in.
  /// - Returns: What it shows.
  static func sample(drawn: Bool = true, key: KeyHash? = nil) -> Watching {
    let display = DisplayInfo(
      id: 1,
      name: "Built-in Retina Display",
      pixelWidth: 3024,
      pixelHeight: 1964,
      pointWidth: 1512,
      pointHeight: 982
    )
    var watching = Watching(name: "Studio", key: key)
    watching.displays = [display]
    watching.display = display
    watching.pictureShown = drawn
    return watching
  }
}
