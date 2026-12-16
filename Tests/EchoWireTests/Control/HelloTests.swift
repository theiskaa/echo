import EchoWire
import Foundation
import Testing

struct HelloTests {
  @Test("a hello of another version is read only as far as its version")
  func otherVersion() {
    let other = WireVersion.current + 1
    let body = Data("ECHO".utf8) + Data([UInt8(other), 0, 0xFF])
    #expect(throws: WireError.otherVersion(other)) {
      try ControlMessage.decode(kind: 1, body: body)
    }
  }

  @Test("a first message that doesn't start with Echo's bytes is refused")
  func notEcho() {
    #expect(throws: WireError.notEcho) {
      try ControlMessage.decode(kind: 2, body: Data("HTTP/1.1".utf8))
    }
  }

  @Test(
    "a hello says the kind of device it comes from, each kind read back as it was written",
    arguments: ViewerKind.allCases
  )
  func device(_ device: ViewerKind) throws {
    let hello = ControlMessage.hello(Hello(name: "Home", device: device))
    let bytes = hello.encoded()
    #expect(bytes.last == device.rawValue)
    #expect(try ControlMessage.decode(kind: bytes[4], body: bytes.dropFirst(Framing.headerSize)) == hello)
  }

  @Test("a hello of a device kind this version doesn't define, or of none, is refused", arguments: [UInt8(0), 4, 0xFF])
  func unknownDevice(_ byte: UInt8) {
    var bytes = ControlMessage.hello(Hello(name: "Home", device: .iPad))
      .encoded()
    bytes[bytes.endIndex - 1] = byte
    let body = bytes.dropFirst(Framing.headerSize)
    #expect(throws: WireError.unknownValue) {
      try ControlMessage.decode(kind: 1, body: body)
    }
  }

  @Test("a hello that ends before its device kind is refused, as a version 4 hello of this version's number would be")
  func noDevice() {
    let bytes = ControlMessage.hello(Hello(name: "Home", device: .mac))
      .encoded()
    let body = bytes.dropFirst(Framing.headerSize)
      .dropLast()
    #expect(throws: WireError.truncated) {
      try ControlMessage.decode(kind: 1, body: body)
    }
  }
}
