extension Pointer {
  /// A place across or down the display as the wire writes it, from its share of the way, kept inside the display.
  ///
  /// - Parameter share: How far across or down, 0 at the start and 1 at the end.
  /// - Returns: The place, 0 to 65,535.
  public static func position(_ share: Double) -> UInt16 {
    let place = min(max(share, 0), 1) * scale
    return UInt16(place.rounded())
  }

  /// How far across or down the display a place the wire writes is.
  ///
  /// - Parameter position: The place, 0 to 65,535.
  /// - Returns: Its share of the way, 0 at the start and 1 at the end.
  public static func share(_ position: UInt16) -> Double {
    Double(position) / scale
  }
}
