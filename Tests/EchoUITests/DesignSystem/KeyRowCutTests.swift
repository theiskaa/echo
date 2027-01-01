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
    #expect(cut.side(of: 2, leading: 0, trailing: 0) == .inView)
    #expect(cut.side(of: 3, leading: 0, trailing: 0) == .after)
  }

  @Test("scrolled to its end a middle cuts only the key before the part in view")
  func atEnd() {
    let view = key * 3.5
    let cut = KeyRowCut(count: 8, key: key, offset: key * 8 - view, view: view)
    #expect(cut.leading == key / 2)
    #expect(cut.trailing == .zero)
    #expect(cut.side(of: 4, leading: 0, trailing: 0) == .before)
    #expect(cut.side(of: 7, leading: 0, trailing: 0) == .inView)
  }

  @Test("at rest on whole keys more wait past the edge they go on at, and past neither end")
  func waits() {
    let start = KeyRowCut(count: 8, key: key, offset: 0, view: key * 3)
    #expect(!start.waitsBefore && start.waitsAfter)
    let end = KeyRowCut(count: 8, key: key, offset: key * 5, view: key * 3)
    #expect(end.waitsBefore && !end.waitsAfter)
    #expect(!KeyRowCut(count: 3, key: key, offset: 0, view: key * 3).waitsAfter)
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
    #expect(cut.side(of: 1, leading: 0, trailing: 0) == .inView)
  }
}
