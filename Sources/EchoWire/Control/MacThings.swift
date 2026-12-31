/// The shared Mac's windows on screen, front to back, and its apps, for a viewer that asked and may control it.
public struct MacThings: WireMessage {
  static let kind: UInt8 = 43
  /// The most windows a message holds.
  public static let mostWindows = 64
  /// The most apps a message holds.
  public static let mostApps = 512
  /// The most bytes the two lists take together: clock replies wait behind them on the lane. Not measured: 16 KiB is
  /// under a tenth of a second at 200 KB a second, and 116 apps, as one Mac has, take about 2 KiB.
  static let longest = 16 * 1_024

  /// The ask it answers.
  public let ask: UInt32
  /// The windows on screen, front to back.
  public let windows: [MacWindow]
  /// The apps, by name.
  public let apps: [String]

  /// Creates the answer with as many windows, then apps, as fit, the first of each.
  ///
  /// - Parameters:
  ///   - ask: The ask it answers.
  ///   - windows: The windows on screen, front to back.
  ///   - apps: The apps' names.
  public init(ask: UInt32, firstOf windows: [MacWindow], apps: [String]) {
    self.ask = ask
    var room = Self.longest
    self.windows = Array(Fitting.first(Self.mostWindows, of: windows, into: &room, size: \.size))
    self.apps = Array(Fitting.first(Self.mostApps, of: apps.map(WireText.fitted), into: &room) { 1 + $0.utf8.count })
  }

  var capacity: Int {
    Framing.headerSize + 4 + 1 + windows.reduce(0) { $0 + $1.size } + 2 + apps.reduce(0) { $0 + 1 + $1.utf8.count }
  }

  init(from reader: inout ByteReader) throws(WireError) {
    ask = try reader.u32()
    let windowCount = Int(try reader.u8())
    guard windowCount <= Self.mostWindows else {
      throw .unknownValue
    }
    var windows: [MacWindow] = []
    for _ in 0..<windowCount {
      windows.append(try MacWindow(from: &reader))
    }
    let appCount = Int(try reader.u16())
    guard appCount <= Self.mostApps else {
      throw .unknownValue
    }
    var apps: [String] = []
    for _ in 0..<appCount {
      apps.append(try reader.text())
    }
    self.windows = windows
    self.apps = apps
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(ask)
    writer.u8(UInt8(windows.count))
    for window in windows {
      window.write(to: &writer)
    }
    writer.u16(UInt16(apps.count))
    for app in apps {
      writer.text(app)
    }
  }
}
