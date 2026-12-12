import EchoLink
import EchoViewer
import EchoWire

extension DisplayInfo {
  /// A laptop's own display.
  static let builtIn = DisplayInfo(
    id: 1,
    name: "Built-in Retina Display",
    pixelWidth: 3024,
    pixelHeight: 1964,
    pointWidth: 1512,
    pointHeight: 982
  )
}

extension Watching {
  /// What a session shows of the Mac "work", on its own display.
  ///
  /// - Parameters:
  ///   - notice: What the Mac said last, if anything.
  ///   - name: The name the Mac gives itself.
  ///   - display: Whether the session knows the display it shows.
  ///   - drawn: Whether its picture drew.
  ///   - key: The key that let this device in.
  /// - Returns: What it shows.
  static func sample(
    _ notice: Notice? = nil,
    named name: String = "work",
    display: Bool = true,
    drawn: Bool = true,
    key: KeyHash? = nil
  ) -> Watching {
    var watching = Watching(name: name, key: key)
    watching.display = display ? .builtIn : nil
    watching.pictureShown = display && drawn
    if let notice {
      watching.note(notice)
    }
    return watching
  }
}
