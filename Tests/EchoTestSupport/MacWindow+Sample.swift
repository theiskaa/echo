import EchoWire

extension MacWindow {
  /// A window over the whole of its display.
  package static func sample(id: UInt32, display: UInt32 = 1, app: String, title: String) -> MacWindow {
    guard let whole = Region(x: 0, y: 0, width: .max, height: .max) else {
      fatalError("the whole display isn't a region")
    }
    return MacWindow(id: id, display: display, place: whole, app: app, title: title)
  }
}
