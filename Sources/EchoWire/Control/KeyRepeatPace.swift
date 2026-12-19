/// How the shared Mac repeats a held key, as its own Keyboard settings say: how long a key is held before it first
/// repeats, then how long between repeats, or not at all. The viewer makes the repeats, as only it knows a key is still
/// held, and makes them at this pace. The shared Mac sends it once the viewer asked (``KeyRepeatWanted``), as one from
/// before reads neither, and again only when it changed.
public struct KeyRepeatPace: WireMessage {
  static let kind: UInt8 = 29

  /// The shortest delay or interval, in microseconds: a millisecond.
  public static let shortest: UInt32 = 1_000
  /// The longest delay or interval, in microseconds: a minute.
  public static let longest: UInt32 = 60_000_000

  /// No key repeats.
  public static let off = KeyRepeatPace(checkedDelay: 0, interval: 0)
  /// macOS's own, on a Mac whose settings are untouched, as its I/O Registry has them: 500 ms before the first repeat
  /// (`HIDInitialKeyRepeat`), then one every 83.333 ms, twelve a second (`HIDKeyRepeat`). A viewer repeats at it until
  /// the shared Mac says its own.
  public static let standard = KeyRepeatPace(checkedDelay: 500_000, interval: 83_333)

  /// How long a key is held before it first repeats, in microseconds; 0 when no key repeats.
  public let delayMicroseconds: UInt32
  /// How long between repeats after the first, in microseconds; 0 when no key repeats.
  public let intervalMicroseconds: UInt32

  /// Creates a pace; nil for a delay or an interval shorter than ``shortest`` or longer than ``longest``.
  ///
  /// - Parameters:
  ///   - delayMicroseconds: How long a key is held before it first repeats.
  ///   - intervalMicroseconds: How long between repeats after the first.
  public init?(delayMicroseconds: UInt32, intervalMicroseconds: UInt32) {
    let range = Self.shortest...Self.longest
    guard range.contains(delayMicroseconds), range.contains(intervalMicroseconds) else {
      return nil
    }
    self.init(checkedDelay: delayMicroseconds, interval: intervalMicroseconds)
  }

  private init(checkedDelay delay: UInt32, interval: UInt32) {
    delayMicroseconds = delay
    intervalMicroseconds = interval
  }

  /// Whether a held key repeats at all.
  public var repeats: Bool {
    delayMicroseconds != 0
  }

  /// How long a key is held before it first repeats.
  public var delay: Duration {
    .microseconds(delayMicroseconds)
  }

  /// How long between repeats after the first.
  public var interval: Duration {
    .microseconds(intervalMicroseconds)
  }

  init(from reader: inout ByteReader) throws(WireError) {
    let delay = try reader.u32()
    let interval = try reader.u32()
    if delay == 0, interval == 0 {
      self = .off
      return
    }
    guard let pace = KeyRepeatPace(delayMicroseconds: delay, intervalMicroseconds: interval) else {
      throw .unknownValue
    }
    self = pace
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(delayMicroseconds)
    writer.u32(intervalMicroseconds)
  }
}
