/// The Macs and Linux computers on the shared Mac's tailnet that its own Tailscale user has, never itself, Macs
/// first: sent once, to a viewer that asked with ``TailnetWanted`` after it was let in, so a device that can't read
/// Tailscale itself still finds them. None says Tailscale answered with no such computer.
public struct TailnetMacs: WireMessage {
  static let kind: UInt8 = 28
  /// The most Macs a message holds: more than a person has, few enough to ask in seconds.
  public static let most = 24

  /// The Macs.
  public let list: [TailnetMac]

  /// Creates the message with the first ``most`` Macs.
  ///
  /// - Parameter list: The Macs.
  public init(firstOf list: [TailnetMac]) {
    self.list = Array(list.prefix(Self.most))
  }

  var capacity: Int {
    Framing.headerSize + 1 + list.reduce(0) { $0 + 1 + $1.name.utf8.count + 1 + $1.route.bytes.count }
  }

  init(from reader: inout ByteReader) throws(WireError) {
    let count = Int(try reader.u8())
    guard count <= Self.most else {
      throw .unknownValue
    }
    var list: [TailnetMac] = []
    for _ in 0..<count {
      list.append(try TailnetMac(from: &reader))
    }
    self.list = list
  }

  func write(to writer: inout ByteWriter) {
    writer.u8(UInt8(list.count))
    for mac in list {
      mac.write(to: &writer)
    }
  }
}
