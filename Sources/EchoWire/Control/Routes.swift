/// This Mac's own ways into the tailnet, sent once in each session, so a viewer that met it on a local network can
/// still reach it away from there. None says it has no route now.
public struct Routes: WireMessage {
  static let kind: UInt8 = 20
  /// The most routes a message holds: a name and two addresses is the usual, and 8 keeps the message small.
  public static let most = 8

  /// The routes.
  public let list: [TailnetRoute]

  /// Creates the message with the first ``most`` routes.
  ///
  /// - Parameter list: The routes.
  public init(firstOf list: [TailnetRoute]) {
    self.list = Array(list.prefix(Self.most))
  }

  var capacity: Int {
    Framing.headerSize + 1 + list.reduce(0) { $0 + 2 + $1.bytes.count }
  }

  init(from reader: inout ByteReader) throws(WireError) {
    let count = Int(try reader.u8())
    guard count <= Self.most else {
      throw .unknownValue
    }
    var list: [TailnetRoute] = []
    for _ in 0..<count {
      list.append(try TailnetRoute(from: &reader))
    }
    self.list = list
  }

  func write(to writer: inout ByteWriter) {
    writer.u8(UInt8(list.count))
    for route in list {
      route.write(to: &writer)
    }
  }
}
