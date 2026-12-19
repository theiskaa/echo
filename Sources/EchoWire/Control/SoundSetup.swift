import Foundation

/// What the viewer needs to decode the shared Mac's sound: the epoch its packets name, the profile chosen, and the Opus
/// encoder's cookie for the decoder.
public struct SoundSetup: Sendable, Equatable {
  /// The longest cookie, in bytes. Apple's Opus encoder makes 28.
  public static let longestCookie = 256

  /// Counts up on the link from 1: every packet of this setup names it.
  public let epoch: UInt32
  /// The profile chosen.
  public let profile: SoundProfile
  /// The bytes Apple's Opus decoder is told before the first packet.
  public let cookie: Data

  /// A setup; nil for epoch 0 or a cookie empty or longer than ``longestCookie``.
  ///
  /// - Parameters:
  ///   - epoch: Its number, 1 or more.
  ///   - profile: The profile chosen.
  ///   - cookie: The encoder's cookie.
  public init?(epoch: UInt32, profile: SoundProfile, cookie: Data) {
    let lengths = 1...Self.longestCookie
    guard epoch != 0, lengths.contains(cookie.count) else {
      return nil
    }
    self.epoch = epoch
    self.profile = profile
    self.cookie = cookie
  }

  init(from reader: inout ByteReader) throws(WireError) {
    let epoch = try reader.u32()
    guard let profile = SoundProfile(rawValue: try reader.u8()) else {
      throw .unknownValue
    }
    // The length is checked before anything is read for it.
    let length = Int(try reader.u16())
    let lengths = 1...Self.longestCookie
    guard lengths.contains(length) else {
      throw .unknownValue
    }
    let cookie = try reader.bytes(length)
    guard let setup = SoundSetup(epoch: epoch, profile: profile, cookie: Data(cookie)) else {
      throw .unknownValue
    }
    self = setup
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(epoch)
    writer.u8(profile.rawValue)
    writer.u16(UInt16(cookie.count))
    writer.bytes(cookie)
  }
}
