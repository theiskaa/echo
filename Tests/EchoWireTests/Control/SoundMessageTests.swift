import EchoWire
import Foundation
import Testing

struct SoundMessageTests {
  // A body as the reader sees it: the message's bytes past its header.
  private static func body(_ message: ControlMessage) -> Data {
    let bytes = message.encoded()
    return Data(bytes.dropFirst(Framing.headerSize))
  }

  @Test("an ask, an answer or a ready that names request 0 or epoch 0 can't be made, nor read")
  func zeroNamesNone() throws {
    #expect(SoundWanted(request: 0, profile: .local) == nil)
    #expect(SoundState(request: 0, answer: .off) == nil)
    #expect(SoundReady(request: 1, epoch: 0) == nil)
    #expect(SoundReady(request: 0, epoch: 1) == nil)
    #expect(SoundSetup(epoch: 0, profile: .local, cookie: Data([1])) == nil)
    #expect(throws: WireError.unknownValue) { try ControlMessage.decode(kind: 31, body: Data([0, 0, 0, 0, 1])) }
    #expect(throws: WireError.unknownValue) { try ControlMessage.decode(kind: 33, body: Data([0, 0, 0, 0, 0])) }
    #expect(throws: WireError.unknownValue) { try ControlMessage.decode(kind: 34, body: Data(repeating: 0, count: 8)) }
  }

  @Test("a profile or state past those defined is refused, and an ask for none reads as off")
  func unknownValues() throws {
    #expect(throws: WireError.unknownValue) { try ControlMessage.decode(kind: 31, body: Data([1, 0, 0, 0, 6])) }
    #expect(throws: WireError.unknownValue) { try ControlMessage.decode(kind: 33, body: Data([1, 0, 0, 0, 7])) }
    let off = try ControlMessage.decode(kind: 31, body: Data([1, 0, 0, 0, 0]))
    #expect(off == .soundWanted(try #require(SoundWanted(request: 1, profile: nil))))
  }

  @Test("a setup's cookie must be 1 to 256 bytes, and its length must match what follows")
  func cookieBounds() throws {
    #expect(SoundSetup(epoch: 1, profile: .local, cookie: Data()) == nil)
    #expect(SoundSetup(epoch: 1, profile: .local, cookie: Data(count: 257)) == nil)
    let longest = try #require(SoundSetup(epoch: 1, profile: .local, cookie: Data(count: 256)))
    let message = ControlMessage.sound(try #require(SoundState(request: 1, answer: .configured(longest))))
    #expect(try ControlMessage.decode(kind: 33, body: Self.body(message)) == message)
    let body = Self.body(message)
    let shortened = body.dropLast()
    #expect(throws: WireError.truncated) { try ControlMessage.decode(kind: 33, body: Data(shortened)) }
    let empty = Data([1, 0, 0, 0, 3, 1, 0, 0, 0, 1, 0, 0])
    #expect(throws: WireError.unknownValue) { try ControlMessage.decode(kind: 33, body: empty) }
  }

  @Test("an answer that isn't configured carries nothing after its state")
  func noSetupBytesWithoutConfigured() throws {
    #expect(throws: WireError.leftover(1)) { try ControlMessage.decode(kind: 33, body: Data([1, 0, 0, 0, 4, 9])) }
  }

  @Test("only the viewer asks and says it is ready, and only the shared Mac answers")
  func senders() throws {
    #expect(ControlMessage.soundWanted(try #require(SoundWanted(request: 1, profile: nil))).sender == .viewer)
    #expect(ControlMessage.soundReady(try #require(SoundReady(request: 1, epoch: 1))).sender == .viewer)
    #expect(ControlMessage.sound(try #require(SoundState(request: 1, answer: .off))).sender == .sharedMac)
  }
}
