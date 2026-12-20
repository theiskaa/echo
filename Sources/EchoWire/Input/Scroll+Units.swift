extension Scroll {
  /// A distance scrolled as the wire writes it: in hundredths of a point or line, rounded, and kept in range.
  ///
  /// - Parameter distance: The distance, in points or lines.
  /// - Returns: The distance in the wire's units.
  public static func units(_ distance: Double) -> Int32 {
    let units = distance * unit
    return Int32(clamping: Int(units.rounded()))
  }
}
