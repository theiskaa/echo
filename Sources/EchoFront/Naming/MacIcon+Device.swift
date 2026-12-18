import EchoModel
import EchoWire

extension MacIcon {
  /// The icon of a device that said what it is when it connected: an iPad or iPhone by its kind whatever its name, and
  /// a Mac by the kind of Mac its name suggests. Only a device never heard from, or heard from before devices said
  /// what they are, is guessed by its name alone.
  ///
  /// - Parameters:
  ///   - device: What the device said it is, if it said.
  ///   - name: The name shown.
  /// - Returns: The icon to draw it with.
  package static func shown(_ device: ViewerKind?, named name: String) -> MacIcon {
    switch device {
    case .iPad: .iPad
    case .iPhone: .iPhone
    case .mac: guessMac(name)
    case nil: guess(name)
    }
  }
}
