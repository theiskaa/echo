import Foundation

/// One datagram of sound from the shared Mac: one Opus packet of a setup's profile, or, with no Opus bytes, the mark
/// that a run of sound ended in silence. A datagram is one message, never split, with no length: its kind, then its
/// body to the end.
public struct SoundPacket: Sendable, Equatable {
  /// The longest datagram, in bytes: well under the 1,200 each Mac offers and any path's packet.
  public static let longest = 1_000
  /// The bytes before the Opus packet.
  public static let headerSize = 21
  /// The longest Opus packet one datagram carries.
  public static let longestOpus = longest - headerSize
  private static let soundKind: UInt8 = 1
  private static let quietKind: UInt8 = 2

  /// The setup it belongs to.
  public let epoch: UInt32
  /// The run of sound between two silences it belongs to, 1 or more.
  public let run: UInt32
  /// Its place in the run, from 0.
  public let sequence: UInt32
  /// When its first sample was captured, in nanoseconds of the shared Mac's host time.
  public let firstSample: UInt64
  /// The Opus packet; empty for the quiet mark.
  public let opus: Data

  /// A packet; nil for epoch or run 0, or Opus bytes longer than ``longestOpus``.
  ///
  /// - Parameters:
  ///   - epoch: The setup it belongs to.
  ///   - run: Its run.
  ///   - sequence: Its place in the run.
  ///   - firstSample: When its first sample was captured.
  ///   - opus: The Opus packet, or nothing for the quiet mark.
  public init?(epoch: UInt32, run: UInt32, sequence: UInt32, firstSample: UInt64, opus: Data) {
    guard epoch != 0, run != 0, opus.count <= Self.longestOpus else {
      return nil
    }
    self.epoch = epoch
    self.run = run
    self.sequence = sequence
    self.firstSample = firstSample
    self.opus = opus
  }

  /// Whether it marks the end of a run in silence.
  public var isQuiet: Bool {
    opus.isEmpty
  }

  /// Reads one datagram.
  ///
  /// - Parameter datagram: The datagram's bytes.
  /// - Throws: ``WireError`` when they aren't a sound packet or quiet mark.
  public init(datagram: Data) throws(WireError) {
    guard datagram.count <= Self.longest else {
      throw .tooLong(datagram.count)
    }
    var reader = ByteReader(datagram)
    let kind = try reader.u8()
    guard kind == Self.soundKind || kind == Self.quietKind else {
      throw .unknownKind(kind)
    }
    let epoch = try reader.u32()
    let run = try reader.u32()
    let sequence = try reader.u32()
    let firstSample = try reader.u64()
    let opus = Data(reader.rest())
    guard (kind == Self.soundKind) != opus.isEmpty,
      let packet = SoundPacket(epoch: epoch, run: run, sequence: sequence, firstSample: firstSample, opus: opus)
    else {
      throw kind == Self.quietKind ? .leftover(opus.count) : .unknownValue
    }
    self = packet
  }

  /// The datagram's bytes.
  public func datagram() -> Data {
    var writer = ByteWriter(capacity: Self.headerSize + opus.count)
    writer.u8(isQuiet ? Self.quietKind : Self.soundKind)
    writer.u32(epoch)
    writer.u32(run)
    writer.u32(sequence)
    writer.u64(firstSample)
    writer.bytes(opus)
    return writer.data
  }
}
