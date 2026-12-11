import CoreGraphics
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StageInputPencilTests {
  private let picture = CGSize(width: 1000, height: 500)
  private let landed = CGPoint(x: 100, y: 100)

  @Test("the Pencil counts clicks within a trackpad's reach, in Touch mode too")
  func pointerReach() {
    let (input, sent) = StageInput.controlling()
    input.pencilPressed(at: landed, in: picture, time: .zero)
    input.release(Click.primary, at: landed, in: picture)
    input.pencilPressed(at: CGPoint(x: 110, y: 100), in: picture, time: .milliseconds(300))
    let counts = sent.all.compactMap { message -> UInt8? in
      guard case .click(let click) = message, click.down else {
        return nil
      }
      return click.count
    }
    #expect(counts == [1, 1])
  }

  @Test("the Pencil hovering moves the Mac's pointer with no button and leaves touch as what the person last used")
  func hoverIsTouch() {
    let (input, sent) = StageInput.controlling()
    input.keyboardAttached()
    input.pencilMoved(to: landed, in: picture)
    guard case .pointer(let moved) = sent.all.last else {
      Issue.record("the pointer didn't move")
      return
    }
    #expect(moved.buttons.isEmpty)
    #expect(input.lastInput == .touch)
  }

  @Test("in Trackpad mode the drawn pointer goes where the Pencil's tip lands")
  func trackpadPointerJumps() {
    let (input, _) = StageInput.controlling()
    input.touchMode = .trackpad
    guard case .pointer(let drawn) = input.pencilPressed(at: landed, in: picture, time: .zero) else {
      Issue.record("the drawn pointer didn't go to the tip")
      return
    }
    #expect(hypot(drawn.x - landed.x, drawn.y - landed.y) < 1)
  }
}
