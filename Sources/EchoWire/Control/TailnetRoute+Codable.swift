extension TailnetRoute: Codable {
  private enum CodingKeys: String, CodingKey {
    case kind
    case bytes
  }

  /// Reads a route kept with a paired Mac; one that isn't a route can't be read.
  ///
  /// - Parameter decoder: The decoder.
  /// - Throws: When it isn't readable, or isn't a route.
  public init(from decoder: any Decoder) throws {
    let values = try decoder.container(keyedBy: CodingKeys.self)
    let kind = try values.decode(UInt8.self, forKey: .kind)
    let bytes = try values.decode([UInt8].self, forKey: .bytes)
    guard let kind = Kind(rawValue: kind), let route = TailnetRoute(kind, bytes: bytes) else {
      throw DecodingError.dataCorruptedError(forKey: .bytes, in: values, debugDescription: "Not a route")
    }
    self = route
  }

  /// Writes the route, as a paired Mac keeps it.
  ///
  /// - Parameter encoder: The encoder.
  /// - Throws: When the encoder fails.
  public func encode(to encoder: any Encoder) throws {
    var values = encoder.container(keyedBy: CodingKeys.self)
    try values.encode(kind.rawValue, forKey: .kind)
    try values.encode(bytes, forKey: .bytes)
  }
}
