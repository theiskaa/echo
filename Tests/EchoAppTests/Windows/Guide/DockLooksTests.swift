import Testing

@testable import EchoApp

@MainActor
struct DockLooksTests {
  // The looks taken as whole waits pass, each finding System Settings' window or not.
  private func steps(_ looks: inout DockLooks, windows: [Bool], hasScreen: Bool = true) -> [DockLooks.Step] {
    windows.map { hasWindow in
      _ = looks.passed(GuideDock.look)
      return looks.look(hasWindow: hasWindow, hasScreen: hasScreen)
    }
  }

  @Test("the card takes its place beside System Settings at the first look that finds its window, and follows it after")
  func beside() {
    var looks = DockLooks()
    #expect(steps(&looks, windows: [false, true, true]) == [.wait, .beside, .follow])
    #expect(looks.isPlaced)
  }

  @Test("with no window by the look its patience ends at, the card shows at the screen's left, once, if there is one")
  func aside() {
    var looks = DockLooks()
    let waiting = Array(repeating: false, count: GuideDock.openPatience - 1)
    let waited = steps(&looks, windows: waiting)
    #expect(waited.allSatisfy { $0 == .wait })
    #expect(steps(&looks, windows: [false], hasScreen: false) == [.wait])
    #expect(steps(&looks, windows: [false, false, true]) == [.aside, .wait, .follow])
  }

  @Test("System Settings is lost once it shows no window for its patience of looks, counted afresh when one is back")
  func lost() {
    var looks = DockLooks()
    let gone = Array(repeating: false, count: GuideDock.patience - 1)
    #expect(steps(&looks, windows: [true] + gone + [true]) == [.beside] + gone.map { _ in .wait } + [.follow])
    #expect(steps(&looks, windows: gone + [false, false]) == gone.map { _ in .wait } + [.lost, .lost])
  }

  @Test("the ghost shows a moment after the card is placed, while wanted, and waits again after the window went")
  func ghost() {
    var looks = DockLooks()
    let before = looks.ghost(hasWindow: true, wanted: true)
    #expect(before == nil)
    _ = steps(&looks, windows: [true])
    let moment = 0..<GuideDock.ghostPatience
    let waiting = moment.map { _ in looks.ghost(hasWindow: true, wanted: true) }
    #expect(waiting.allSatisfy { $0 == false })
    let unwanted = looks.ghost(hasWindow: true, wanted: false)
    let shown = looks.ghost(hasWindow: true, wanted: true)
    #expect(unwanted == nil)
    #expect(shown == true)
    let gone = looks.ghost(hasWindow: false, wanted: true)
    let back = looks.ghost(hasWindow: true, wanted: true)
    #expect(gone == nil)
    #expect(back == false)
  }

  @Test("a new shape of the guide makes the ghost wait its moment again")
  func restarted() {
    var looks = DockLooks()
    _ = steps(&looks, windows: [true])
    for _ in 0...GuideDock.ghostPatience {
      _ = looks.ghost(hasWindow: true, wanted: true)
    }
    looks.restartGhost()
    let after = looks.ghost(hasWindow: true, wanted: true)
    #expect(after == false)
  }

  @Test("a look comes each eighth of a second, and between looks only while a button is down on a placed card")
  func waits() {
    var looks = DockLooks()
    #expect(looks.wait(mouseDown: true) == GuideDock.look)
    _ = steps(&looks, windows: [true])
    #expect(looks.wait(mouseDown: false) == GuideDock.look)
    #expect(looks.wait(mouseDown: true) == GuideDock.closeLook)
    let between = looks.passed(GuideDock.closeLook)
    #expect(!between)
    #expect(looks.wait(mouseDown: false) == GuideDock.look - GuideDock.closeLook)
    let due = looks.passed(GuideDock.look - GuideDock.closeLook)
    #expect(due)
  }
}
