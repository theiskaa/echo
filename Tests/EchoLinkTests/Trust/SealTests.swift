import EchoTestSupport
import Foundation
import Testing

@testable import EchoLink

struct SealTests {
  @Test("a serial older than the one recorded, as a slower copy of Echo would record, never lowers it")
  func neverLowers() {
    let seal = TestSeal.make()
    seal.record(5)
    seal.record(3)
    #expect(seal.latest == 5)
  }

  @Test("a seal made for reading checks what this Mac signed, and can neither sign nor record a serial")
  func readOnly() throws {
    let seal = TestSeal.make()
    let data = Data("a list".utf8)
    let signature = try #require(seal.sign(data))
    seal.record(5)
    let reading = seal.readOnly
    #expect(reading.verifies(signature, of: data))
    #expect(!reading.verifies(signature, of: Data("another".utf8)))
    #expect(reading.sign(data) == nil)
    #expect(reading.latest == 5)
    reading.record(9)
    #expect(seal.latest == 5)
  }
}
