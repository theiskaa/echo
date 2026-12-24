import EchoTestSupport
import Foundation
import Testing

@testable import EchoLink

struct SealCounterTests {
  @Test("the serial reads zero only when there is none yet; a failure or bytes that aren't a serial are unknown")
  func serial() {
    #expect(SealCounter.serial(.absent) == 0)
    #expect(SealCounter.serial(.found(Data([0, 0, 0, 0, 0, 0, 1, 2]))) == 258)
    #expect(SealCounter.serial(.found(Data([1, 2]))) == nil)
    #expect(SealCounter.serial(.unreadable) == nil)
  }

  @Test("a counter made for reading keeps no serial, so a seal over it can't raise the newest")
  func readOnly() {
    let counter = SealCounter.unsaved()
    counter.readOnly.write(7)
    #expect(counter.read() == 0)
    #expect(counter.readOnly.read() == 0)
  }
}
