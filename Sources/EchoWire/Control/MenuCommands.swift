/// The menu commands of the app in front on the shared Mac, after its windows and apps (``MacThings``), as reading an
/// app's menus takes longer.
public struct MenuCommands: WireMessage {
  static let kind: UInt8 = 44
  /// The most commands a message holds.
  public static let most = 1_024
  /// The most bytes they take: clock replies wait behind them on the lane. Not measured: 32 KiB is a sixth of a second
  /// at 200 KB a second, and 469 commands, the most of nine apps on one Mac, take about 21 KiB.
  static let longest = 32 * 1_024

  /// The ask it answers.
  public let ask: UInt32
  /// Its commands that are on, in its menus' order.
  public let list: [MenuCommand]

  /// Creates the answer with the first commands that fit.
  ///
  /// - Parameters:
  ///   - ask: The ask it answers.
  ///   - list: Its commands, in its menus' order.
  public init(ask: UInt32, firstOf list: [MenuCommand]) {
    self.ask = ask
    var room = Self.longest
    self.list = Array(Fitting.first(Self.most, of: list, into: &room, size: \.size))
  }

  var capacity: Int {
    Framing.headerSize + 4 + 2 + list.reduce(0) { $0 + $1.size }
  }

  init(from reader: inout ByteReader) throws(WireError) {
    ask = try reader.u32()
    let count = Int(try reader.u16())
    guard count <= Self.most else {
      throw .unknownValue
    }
    var list: [MenuCommand] = []
    for _ in 0..<count {
      list.append(try MenuCommand(from: &reader))
    }
    self.list = list
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(ask)
    writer.u16(UInt16(list.count))
    for command in list {
      command.write(to: &writer)
    }
  }
}
