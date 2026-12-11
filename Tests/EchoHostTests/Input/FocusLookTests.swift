import CoreGraphics
import EchoWire
import Testing

@testable import EchoHost

struct FocusLookTests {
  private func key(_ code: UInt16, down: Bool = true, _ modifiers: Modifiers = []) throws -> InputMessage {
    .key(try #require(Key(code: code, down: down, modifiers: modifiers)))
  }

  @Test("a primary click's up brings a look where it was; its down and other buttons bring none")
  func clicks() throws {
    let up = try #require(Click(button: Click.primary, down: false, count: 1, x: 7, y: 9))
    let down = try #require(Click(button: Click.primary, down: true, count: 1, x: 0, y: 0))
    let secondary = try #require(Click(button: Click.secondary, down: false, count: 1, x: 0, y: 0))
    #expect(FocusLook.after(.click(up)) == .click(x: 7, y: 9))
    #expect(FocusLook.after(.click(down)) == nil)
    #expect(FocusLook.after(.click(secondary)) == nil)
  }

  @Test("Esc, Tab, Return, a key with ⌘ or ⌃, and a system action bring a look; typing and keys going up don't")
  func keys() throws {
    for code: UInt16 in [53, 48, 36] {
      #expect(FocusLook.after(try key(code)) == .keys)
    }
    #expect(FocusLook.after(try key(49, [.command])) == .keys)
    #expect(FocusLook.after(try key(0, [.control])) == .keys)
    #expect(FocusLook.after(try key(0, [.shift])) == nil)
    #expect(FocusLook.after(try key(36, down: false)) == nil)
    #expect(FocusLook.after(.systemAction(SystemActionRequest(.missionControl))) == .keys)
  }

  @Test("only a click inside the focused element's frame raises the turn, and never a key or an unknown frame")
  func raises() {
    let display = CGRect(x: 100, y: 0, width: 1000, height: 500)
    let field = CGRect(x: 100, y: 0, width: 500, height: 250)
    let inside = FocusLook.click(x: 0, y: 0)
    let outside = FocusLook.click(x: .max, y: .max)
    #expect(inside.raises(field, on: display))
    #expect(!outside.raises(field, on: display))
    #expect(!inside.raises(nil, on: display))
    #expect(!FocusLook.keys.raises(field, on: display))
  }
}
