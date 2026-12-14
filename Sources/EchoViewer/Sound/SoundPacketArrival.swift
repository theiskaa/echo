import EchoWire

/// A sound packet as the queue sees it: whose setup and run it is, its turn, and what it plays.
struct SoundPacketArrival: Sendable, Equatable {
  let epoch: UInt32
  let run: UInt32
  let sequence: UInt32
  let piece: SoundPiece

  /// A packet off the wire.
  init(_ packet: SoundPacket) {
    epoch = packet.epoch
    run = packet.run
    sequence = packet.sequence
    piece = packet.isQuiet ? .quiet : .sound(packet.opus)
  }
}
