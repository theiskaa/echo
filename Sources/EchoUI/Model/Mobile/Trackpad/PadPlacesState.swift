/// The place on the pad under the picture as the person has it (``PadPlaces``): on which side it stands, and whether
/// it was used, as it shows faintly until it first is, then fades to nearly nothing.
public struct PadPlacesState: Hashable, Sendable {
  /// Whether it stands on the pad's left, with Left Hand on in Settings › Touch.
  public var leftHanded: Bool
  /// Whether the corner was ever tapped to right-click.
  public var cornerUsed: Bool

  /// Creates the state.
  public init(leftHanded: Bool = false, cornerUsed: Bool = false) {
    self.leftHanded = leftHanded
    self.cornerUsed = cornerUsed
  }

  /// The state once a place was used.
  ///
  /// - Parameter place: The place.
  /// - Returns: The state with it used.
  public func using(_ place: PadPlaces.Place) -> Self {
    var used = self
    switch place {
    case .corner: used.cornerUsed = true
    case .pad: break
    }
    return used
  }
}
