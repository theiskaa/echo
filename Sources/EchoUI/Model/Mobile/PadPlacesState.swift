/// The places on the pad under the picture as the person has them (``PadPlaces``): on which side they stand, and
/// whether each was used, as each shows faintly until it first is, then fades to nearly nothing.
public struct PadPlacesState: Hashable, Sendable {
  /// Whether they stand on the pad's left, with Left Hand on in Settings › Touch.
  public var leftHanded: Bool
  /// Whether the corner was ever tapped to right-click.
  public var cornerUsed: Bool
  /// Whether the strip was ever stroked to scroll.
  public var stripUsed: Bool

  /// Creates the state.
  public init(leftHanded: Bool = false, cornerUsed: Bool = false, stripUsed: Bool = false) {
    self.leftHanded = leftHanded
    self.cornerUsed = cornerUsed
    self.stripUsed = stripUsed
  }

  /// The state once a place was used.
  ///
  /// - Parameter place: The place.
  /// - Returns: The state with it used.
  public func using(_ place: PadPlaces.Place) -> Self {
    var used = self
    switch place {
    case .corner: used.cornerUsed = true
    case .strip: used.stripUsed = true
    case .pad: break
    }
    return used
  }
}
