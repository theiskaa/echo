import EchoModel
import EchoWire

/// A name and an icon chosen for a Mac. Either left nil is automatic: the Mac's own name, and the icon the name shown
/// suggests.
package struct MacLook: Equatable, Codable {
  /// The name chosen, already ``MacName/chosen(_:own:)``.
  package var name: String?
  /// The icon chosen.
  package var icon: MacIcon?

  /// Whether nothing is chosen.
  package var isEmpty: Bool {
    name == nil && icon == nil
  }

  /// Creates a look.
  ///
  /// - Parameters:
  ///   - name: The name chosen, if any.
  ///   - icon: The icon chosen, if any.
  package init(name: String? = nil, icon: MacIcon? = nil) {
    self.name = name
    self.icon = icon
  }

  /// Reads a saved look. An icon a later version added, which this one doesn't draw, is automatic here.
  ///
  /// - Throws: When the saved look isn't readable.
  package init(from decoder: any Decoder) throws {
    let values = try decoder.container(keyedBy: CodingKeys.self)
    name = try values.decodeIfPresent(String.self, forKey: .name)
    icon = try values.decodeIfPresent(String.self, forKey: .icon)
      .flatMap(MacIcon.init(rawValue:))
  }

  /// The name shown.
  ///
  /// - Parameter own: The Mac's own name.
  /// - Returns: The name chosen, else its own.
  package func shownName(own: String) -> String {
    name ?? own
  }

  /// The icon drawn.
  ///
  /// - Parameters:
  ///   - own: The Mac's own name.
  ///   - device: What the device said it is when it connected here, if it did.
  /// - Returns: The icon chosen, else the one its kind and the name shown suggest.
  package func shownIcon(own: String, device: ViewerKind? = nil) -> MacIcon {
    icon ?? .shown(device, named: shownName(own: own))
  }
}
