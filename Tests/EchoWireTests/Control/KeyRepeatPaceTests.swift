import EchoWire
import Foundation
import Testing

struct KeyRepeatPaceTests {
  @Test("a key repeat pace shorter than a millisecond or longer than a minute can't be made, nor read")
  func outOfRange() throws {
    #expect(KeyRepeatPace.shortest == 1_000)
    #expect(KeyRepeatPace.longest == 60_000_000)
    #expect(KeyRepeatPace(delayMicroseconds: 1_000, intervalMicroseconds: 60_000_000) != nil)
    #expect(KeyRepeatPace(delayMicroseconds: 999, intervalMicroseconds: 1_000) == nil)
    #expect(KeyRepeatPace(delayMicroseconds: 1_000, intervalMicroseconds: 60_000_001) == nil)
    #expect(KeyRepeatPace(delayMicroseconds: 0, intervalMicroseconds: 0) == nil)
    #expect(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 0) == nil)
    let pace = try #require(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000))
    let body = ControlMessage.keyRepeatPace(pace)
      .encoded()
      .dropFirst(Framing.headerSize)
    // A delay of 0 with an interval, a delay with an interval of 0, then an interval past a minute.
    let changes: [(Int, [UInt8])] = [(0, [0, 0, 0, 0]), (4, [0, 0, 0, 0]), (4, [0x01, 0x87, 0x93, 0x03])]
    for (at, bytes) in changes {
      var changed = Data(body)
      changed.replaceSubrange(at..<(at + bytes.count), with: bytes)
      #expect(throws: WireError.unknownValue) {
        try ControlMessage.decode(kind: 29, body: changed)
      }
    }
  }

  @Test("off goes as a zero delay and interval, reads back as off, and repeats nothing")
  func off() throws {
    let body = ControlMessage.keyRepeatPace(.off)
      .encoded()
      .dropFirst(Framing.headerSize)
    #expect(Array(body) == Array(repeating: 0, count: 8))
    #expect(try ControlMessage.decode(kind: 29, body: Data(body)) == .keyRepeatPace(.off))
    #expect(!KeyRepeatPace.off.repeats)
    #expect(KeyRepeatPace.standard.repeats)
  }

  @Test("only the shared Mac says how it repeats a held key")
  func sender() {
    #expect(ControlMessage.keyRepeatPace(.standard).sender == .sharedMac)
  }
}
