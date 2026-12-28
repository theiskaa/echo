import CoreGraphics
import Testing

@testable import EchoUI

struct AllKeysLayoutTests {
  @Test("beside a fold All Keys is no larger than its side of it, over its key or under it, and with none has no end")
  func besideFold() {
    let clear = AllKeysLayout.popoverClear
    let down = CGRect(x: 455, y: 0, width: 40, height: 600)
    let foot = CGRect(x: 380, y: 520, width: 36, height: 44)
    let book = AllKeysLayout.most(over: foot, in: CGSize(width: 951, height: 600), clear: [down])
    #expect(book == CGSize(width: 455 - clear, height: 520 - clear))
    let across = CGRect(x: 0, y: 380, width: 669, height: 40)
    let under = CGRect(x: 380, y: 430, width: 36, height: 44)
    let laptop = AllKeysLayout.most(over: under, in: CGSize(width: 669, height: 850), clear: [across])
    #expect(laptop.width == .infinity)
    #expect(laptop.height == 850 - 474 - clear)
    let lifted = CGRect(x: 380, y: 320, width: 36, height: 44)
    let over = AllKeysLayout.most(over: lifted, in: CGSize(width: 669, height: 850), clear: [across])
    #expect(over.height == 320 - clear)
    #expect(AllKeysLayout.most(over: foot, in: CGSize(width: 951, height: 600), clear: []).height == .infinity)
  }
}
