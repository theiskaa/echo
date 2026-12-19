import CoreGraphics
import Testing

@testable import EchoUI

struct KeyRowCutTests {
  private let key: CGFloat = 44

  @Test("at its start a middle cuts only the key after the part in view")
  func atStart() {
    let cut = KeyRowCut(count: 8, key: key, offset: 0, view: key * 3.5)
    #expect(cut.leading == .zero)
    #expect(cut.trailing == key / 2)
    #expect(cut.isWhole(2))
    #expect(!cut.isWhole(3))
    #expect(cut.isAfter(3))
  }

  @Test("scrolled to its end a middle cuts only the key before the part in view")
  func atEnd() {
    let view = key * 3.5
    let cut = KeyRowCut(count: 8, key: key, offset: key * 8 - view, view: view)
    #expect(cut.leading == key / 2)
    #expect(cut.trailing == .zero)
    #expect(!cut.isWhole(4))
    #expect(!cut.isAfter(4))
    #expect(cut.isWhole(7))
  }

  @Test("an offset past either end counts as that end")
  func clamped() {
    let view = key * 3.5
    let start = KeyRowCut(count: 8, key: key, offset: 0, view: view)
    #expect(KeyRowCut(count: 8, key: key, offset: -30, view: view) == start)
  }

  @Test("an edge resting within half a point of a key's side cuts nothing there")
  func slack() {
    let cut = KeyRowCut(count: 8, key: key, offset: key - 0.3, view: key * 3)
    #expect(cut.leading == .zero)
    #expect(cut.isWhole(1))
  }
}
