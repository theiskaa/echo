import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

struct SoundQueueTests {
  private static func packet(_ sequence: UInt32, run: UInt32 = 1, epoch: UInt32 = 3) throws -> SoundPacketArrival {
    let opus = Data([UInt8(truncatingIfNeeded: sequence) | 0x80])
    return SoundPacketArrival(
      try #require(SoundPacket(epoch: epoch, run: run, sequence: sequence, firstSample: 0, opus: opus))
    )
  }

  private static func sound(_ sequence: UInt32) -> SoundPiece {
    .sound(Data([UInt8(truncatingIfNeeded: sequence) | 0x80]))
  }

  @Test("over datagrams that lose, repeat and delay, what plays is in order, once each, with the lost one missing")
  func throughFaults() async throws {
    let fates: [Int: DatagramFate] = [5: .lost, 7: .twice, 10: .late(2)]
    let (mac, viewer, close) = Datagrams.memoryPair { fates[$0] ?? .arrives }
    #expect(await viewer.open())
    for sequence in UInt32(0)..<20 {
      let packet = try #require(
        SoundPacket(epoch: 3, run: 1, sequence: sequence, firstSample: 0, opus: Data([UInt8(sequence) | 0x80]))
      )
      try await mac.send(packet.datagram())
    }
    var queue = SoundQueue(epoch: 3, depth: 4, reorderWait: .milliseconds(20))
    var played: [SoundPiece] = []
    // Nineteen of twenty arrive, one of them twice, and the tenth after the twelfth.
    for _ in 0..<20 {
      played += queue.put(SoundPacketArrival(try SoundPacket(datagram: try await viewer.receive())), at: .zero)
    }
    close()
    let sequences = UInt32(0)..<20
    let expected = sequences.map { $0 == 5 ? SoundPiece.missing : Self.sound($0) }
    #expect(played == expected)
  }

  @Test("another setup's packets, an earlier run's, and one later than its turn are dropped, and counted")
  func dropped() throws {
    var queue = SoundQueue(epoch: 3, depth: 4, reorderWait: .milliseconds(20))
    #expect(queue.put(try Self.packet(0, epoch: 2), at: .zero).isEmpty)
    #expect(queue.put(try Self.packet(0, run: 2), at: .zero) == [Self.sound(0)])
    #expect(queue.put(try Self.packet(1, run: 1), at: .zero).isEmpty)
    #expect(queue.put(try Self.packet(1, run: 2), at: .zero) == [Self.sound(1)])
    #expect(queue.put(try Self.packet(0, run: 2), at: .zero).isEmpty)
    #expect(queue.dropped == 3)
  }

  @Test("a missing packet is given up once the next has waited the reorder wait from its own arrival, and no later")
  func deadline() throws {
    var queue = SoundQueue(epoch: 3, depth: 4, reorderWait: .milliseconds(20))
    _ = queue.put(try Self.packet(0), at: .zero)
    #expect(queue.deadline == nil)
    #expect(queue.put(try Self.packet(2), at: .milliseconds(10)).isEmpty)
    #expect(queue.put(try Self.packet(4), at: .milliseconds(15)).isEmpty)
    #expect(queue.deadline == .milliseconds(30))
    #expect(queue.due(at: .milliseconds(29)).isEmpty)
    #expect(queue.due(at: .milliseconds(30)) == [.missing, Self.sound(2)])
    #expect(queue.deadline == .milliseconds(35))
    #expect(queue.due(at: .milliseconds(34)).isEmpty)
    #expect(queue.due(at: .milliseconds(35)) == [.missing, Self.sound(4)])
    #expect(queue.deadline == nil)
  }

  @Test("a packet that comes after its wait ran out is too late, even before the speaker asked")
  func lateAfterDeadline() throws {
    var queue = SoundQueue(epoch: 3, depth: 4, reorderWait: .milliseconds(20))
    _ = queue.put(try Self.packet(0), at: .zero)
    #expect(queue.put(try Self.packet(2), at: .milliseconds(10)).isEmpty)
    #expect(queue.put(try Self.packet(1), at: .milliseconds(31)) == [.missing, Self.sound(2)])
    #expect(queue.dropped == 1)
  }

  @Test("at a profile's own depth, a packet that comes just ahead of its turn still waits for the one before")
  func productionDepths() throws {
    for profile in [SoundProfile.local, .tailnet, .poorPath, .cellular, .lowData] {
      var queue = SoundQueue(epoch: 3, depth: Hearing.depth(for: profile), reorderWait: Hearing.reorderWait)
      #expect(queue.put(try Self.packet(1), at: .zero).isEmpty)
      #expect(queue.put(try Self.packet(0), at: .milliseconds(1)) == [Self.sound(0), Self.sound(1)])
    }
  }

  @Test("a newer run ends the one before when its quiet packet was lost, and what of it waited goes")
  func lostQuiet() throws {
    var queue = SoundQueue(epoch: 3, depth: 4, reorderWait: .milliseconds(20))
    _ = queue.put(try Self.packet(0), at: .zero)
    #expect(queue.put(try Self.packet(2), at: .zero).isEmpty)
    #expect(queue.put(try Self.packet(0, run: 2), at: .zero) == [.quiet, Self.sound(0)])
    #expect(queue.dropped == 1)
  }

  @Test("a run's first packet to arrive waits for the earlier ones of it, down to its first")
  func runStartWaits() throws {
    var queue = SoundQueue(epoch: 3, depth: 4, reorderWait: .milliseconds(20))
    #expect(queue.put(try Self.packet(1, run: 2), at: .zero).isEmpty)
    #expect(queue.put(try Self.packet(0, run: 2), at: .milliseconds(5)) == [Self.sound(0), Self.sound(1)])
  }

  @Test("after a quiet packet nothing more of its run plays")
  func quietIsTerminal() throws {
    var queue = SoundQueue(epoch: 3, depth: 4, reorderWait: .milliseconds(20))
    _ = queue.put(try Self.packet(0), at: .zero)
    let silent = try #require(SoundPacket(epoch: 3, run: 1, sequence: 1, firstSample: 0, opus: Data()))
    #expect(queue.put(SoundPacketArrival(silent), at: .zero) == [.quiet])
    #expect(queue.put(try Self.packet(2), at: .zero).isEmpty)
    #expect(queue.put(try Self.packet(0, run: 2), at: .zero) == [Self.sound(0)])
  }

  @Test(
    "a packet past what may wait gives up the one missing before it; a jump further drops what waited and starts afresh"
  )
  func bounded() throws {
    var queue = SoundQueue(epoch: 3, depth: 2, reorderWait: .milliseconds(20))
    _ = queue.put(try Self.packet(0), at: .zero)
    #expect(queue.put(try Self.packet(2), at: .zero).isEmpty)
    #expect(queue.put(try Self.packet(3), at: .zero) == [.missing, Self.sound(2), Self.sound(3)])
    #expect(queue.put(try Self.packet(5), at: .zero).isEmpty)
    #expect(queue.put(try Self.packet(1_000), at: .zero) == [.quiet, Self.sound(1_000)])
  }

  @Test("a quiet packet gives up what is missing before it, so nothing waits for one that comes later")
  func quietEnds() throws {
    var queue = SoundQueue(epoch: 3, depth: 4, reorderWait: .milliseconds(20))
    _ = queue.put(try Self.packet(0), at: .zero)
    #expect(queue.put(try Self.packet(2), at: .zero).isEmpty)
    let silent = try #require(SoundPacket(epoch: 3, run: 1, sequence: 3, firstSample: 0, opus: Data()))
    let quiet = SoundPacketArrival(silent)
    #expect(queue.put(quiet, at: .zero) == [.missing, Self.sound(2), .quiet])
    #expect(queue.put(try Self.packet(1), at: .zero).isEmpty)
  }
}
