import EchoWire
import Foundation

/// Numbers one setup's chunks as the wire carries them: a run from 1, each packet's time one more in its run, and a new
/// run after each silence.
struct SoundNumbering: Equatable {
  /// The setup's epoch.
  let epoch: UInt32
  private var run: UInt32 = 1
  private var sequence: UInt32 = 0

  /// Numbering for a setup.
  ///
  /// - Parameter epoch: The setup's epoch.
  init(epoch: UInt32) {
    self.epoch = epoch
  }

  /// The datagram for the next chunk; nil for a lost packet's time, or a packet longer than one datagram carries,
  /// which is dropped: either way its number is used, so the viewer fills its time.
  ///
  /// - Parameter chunk: The chunk.
  /// - Returns: Its datagram, or nil.
  mutating func datagram(for chunk: SoundChunk) -> Data? {
    let packet: SoundPacket?
    switch chunk {
    case .sound(let opus, let at):
      packet = SoundPacket(epoch: epoch, run: run, sequence: sequence, firstSample: at, opus: Data(opus))
      sequence &+= 1
    case .lost:
      packet = nil
      sequence &+= 1
    case .quiet(let at):
      packet = SoundPacket(epoch: epoch, run: run, sequence: sequence, firstSample: at, opus: Data())
      run &+= 1
      sequence = 0
    }
    return packet?.datagram()
  }
}
