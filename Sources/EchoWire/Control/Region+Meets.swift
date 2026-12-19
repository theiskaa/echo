extension Region {
  /// Whether this region and `other` share any part, their edges touching among them.
  ///
  /// - Parameter other: The other region.
  /// - Returns: Whether they do.
  public func meets(_ other: Region) -> Bool {
    Int(x) <= Int(other.x) + Int(other.width) && Int(other.x) <= Int(x) + Int(width)
      && Int(y) <= Int(other.y) + Int(other.height) && Int(other.y) <= Int(y) + Int(height)
  }
}
