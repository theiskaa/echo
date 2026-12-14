import Foundation

/// What an Opus packet's first bytes say of its length (RFC 6716, 3.1 and 3.2): how many samples it holds at 48 kHz in
/// each channel, so one that isn't the setup's length is taken as not decodable rather than played too long or short.
enum OpusFraming {
  // The longest a packet may last: 120 ms.
  private static let longest = 5_760

  /// The samples at 48 kHz a packet holds in each channel: its frames' length times their count; nil for one that
  /// holds none, says nothing of its count, or lasts longer than a packet may.
  ///
  /// - Parameter packet: The packet.
  /// - Returns: The samples, or nil.
  static func samples(in packet: Data) -> Int? {
    guard let toc = packet.first else {
      return nil
    }
    let count: Int
    switch toc & 0b11 {
    case 0:
      count = 1
    case 1, 2:
      count = 2
    default:
      // Code 3 says its count in the next byte's low six bits.
      guard packet.count > 1 else {
        return nil
      }
      count = Int(packet[packet.index(after: packet.startIndex)] & 0b11_1111)
    }
    let total = frameSamples(toc: toc) * count
    guard count > 0, total <= longest else {
      return nil
    }
    return total
  }

  // One frame's samples at 48 kHz, from its configuration, in tenths of a millisecond by mode: SILK, then hybrid,
  // then CELT.
  private static func frameSamples(toc: UInt8) -> Int {
    let config = Int(toc >> 3)
    let tenths: Int
    switch config {
    case 0...11:
      tenths = [100, 200, 400, 600][config % 4]
    case 12...15:
      tenths = [100, 200][config % 2]
    default:
      tenths = [25, 50, 100, 200][config % 4]
    }
    return tenths * 48 / 10
  }
}
