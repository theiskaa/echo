/// The viewer asks to hear the shared Mac in a profile, or to stop. Sent only after the session's second welcome and
/// only when the person asks; each takes the place of every one before.
public struct SoundWanted: WireMessage {
  static let kind: UInt8 = 31

  /// Counts up on the link from 1, so an answer names the ask it answers.
  public let request: UInt32
  /// The profile wanted, or nil to stop.
  public let profile: SoundProfile?

  /// An ask; nil for request 0, which names none.
  ///
  /// - Parameters:
  ///   - request: The ask's number, 1 or more.
  ///   - profile: The profile wanted, or nil to stop.
  public init?(request: UInt32, profile: SoundProfile?) {
    guard request != 0 else {
      return nil
    }
    self.request = request
    self.profile = profile
  }

  init(from reader: inout ByteReader) throws(WireError) {
    let request = try reader.u32()
    let byte = try reader.u8()
    let profile = SoundProfile(rawValue: byte)
    guard request != 0, byte == 0 || profile != nil else {
      throw .unknownValue
    }
    self.request = request
    self.profile = profile
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(request)
    writer.u8(profile?.rawValue ?? 0)
  }
}
