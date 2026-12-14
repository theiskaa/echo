import Testing

@testable import EchoViewer

/// How much sound waits, from how unevenly packets arrive against their capture times.
struct SoundJitterTests {
  // Packets of 20 ms, each arriving `late` milliseconds after it would on a steady link, from second `from`.
  private static func arrive(
    _ jitter: inout SoundJitter,
    packets: Range<Int>,
    late: (Int) -> Int = { _ in 0 }
  ) {
    for packet in packets {
      let captured = UInt64(packet * 20_000_000)
      jitter.arrived(captured: captured, at: .milliseconds(packet * 20 + late(packet)))
    }
  }

  @Test("a steady link keeps the least, 60 ms")
  func steady() {
    var jitter = SoundJitter(packetFrames: 960)
    Self.arrive(&jitter, packets: 0..<500)
    #expect(jitter.aim == SoundJitter.least)
  }

  @Test("a stall of 100 ms raises the aim at once to the stall, a packet and the spare")
  func stallRaises() {
    var jitter = SoundJitter(packetFrames: 960)
    Self.arrive(&jitter, packets: 0..<100)
    // Five packets held back until the sixth's time, as Wi-Fi does, then let go together.
    Self.arrive(&jitter, packets: 100..<106) { 100 - ($0 - 100) * 20 }
    #expect(jitter.aim == 100 * 48 + 960 + SoundJitter.spare)
  }

  @Test("however long a stall, no more than 150 ms waits")
  func bounded() {
    var jitter = SoundJitter(packetFrames: 960)
    Self.arrive(&jitter, packets: 0..<100)
    Self.arrive(&jitter, packets: 100..<101) { _ in 900 }
    #expect(jitter.aim == SoundJitter.most)
  }

  @Test("once the stall is forgotten the aim shrinks a millisecond a second, never at once")
  func shrinksSlowly() {
    var jitter = SoundJitter(packetFrames: 960)
    Self.arrive(&jitter, packets: 0..<100)
    Self.arrive(&jitter, packets: 100..<101) { _ in 100 }
    let raised = jitter.aim
    // Ten steady seconds: the stall's second is long forgotten by the last two.
    Self.arrive(&jitter, packets: 101..<601) { _ in 100 }
    #expect(jitter.aim < raised)
    #expect(jitter.aim > raised - 48 * 10)
    #expect(jitter.aim > SoundJitter.least)
  }

  @Test("a stall before a long silence is forgotten by the time sound comes again")
  func forgetsOverSilence() {
    var jitter = SoundJitter(packetFrames: 960)
    Self.arrive(&jitter, packets: 0..<100)
    Self.arrive(&jitter, packets: 100..<101) { _ in 100 }
    #expect(jitter.aim > SoundJitter.least)
    // Two minutes on, a steady second.
    Self.arrive(&jitter, packets: 6_100..<6_150)
    #expect(jitter.aim == SoundJitter.least)
  }

  @Test("capture times anywhere on the other Mac's clock, even at its ends, keep the aim within its bounds")
  func extremeTimes() {
    var jitter = SoundJitter(packetFrames: 960)
    for captured in [UInt64.max, 0, UInt64(Int64.max), UInt64(Int64.max) + 1, 1] {
      jitter.arrived(captured: captured, at: .milliseconds(5))
    }
    #expect(jitter.aim >= SoundJitter.least)
    #expect(jitter.aim <= SoundJitter.most)
  }

  @Test("a speaker that plays much at once has that much, a packet and the spare waiting, up to 150 ms")
  func rendering() {
    let jitter = SoundJitter(packetFrames: 960)
    #expect(jitter.aim(rendering: 1_024) == SoundJitter.least)
    #expect(jitter.aim(rendering: 4_096) == 4_096 + 960 + SoundJitter.spare)
    #expect(jitter.aim(rendering: 9_000) == SoundJitter.most)
  }
}
