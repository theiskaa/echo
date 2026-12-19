/// The viewer's first message: it is Echo, of this version, its name, and what kind of device it is.
public struct Hello: WireMessage {
  static let kind: UInt8 = 1

  /// The viewer's name, as people call it.
  public var name: String
  /// What kind of device the viewer is.
  public var device: ViewerKind

  /// Creates a hello.
  ///
  /// - Parameters:
  ///   - name: The viewer's name.
  ///   - device: What kind of device it is.
  public init(name: String, device: ViewerKind) {
    self.name = name
    self.device = device
  }

  init(from reader: inout ByteReader) throws(WireError) {
    try WireVersion.check(&reader)
    name = try reader.text()
    guard let device = ViewerKind(rawValue: try reader.u8()) else {
      throw .unknownValue
    }
    self.device = device
  }

  func write(to writer: inout ByteWriter) {
    WireVersion.write(to: &writer)
    writer.text(name)
    writer.u8(device.rawValue)
  }
}
