import CoreGraphics
import EchoWire
import Testing

@testable import EchoMobile

struct CursorLookTests {
  @Test("every pointer shape has a look in its symbol's box, the copy and the link the arrow with a badge")
  func everyShape() throws {
    let shapes = (1...16)
      .compactMap(PointerShape.init(rawValue:))
    #expect(shapes.count == 16)
    for shape in shapes {
      let look = CursorLook.look(shape)
      #expect(!look.symbol.isEmpty)
      #expect(look.hotSpot.x >= 0 && look.hotSpot.x <= 1 && look.hotSpot.y >= 0 && look.hotSpot.y <= 1)
    }
    let arrow = CursorLook.look(.arrow)
    for shape in [PointerShape.copy, .link] {
      let look = CursorLook.look(shape)
      #expect(look.symbol == arrow.symbol)
      #expect(look.hotSpot == arrow.hotSpot)
      #expect(look.badge != nil)
    }
    #expect(CursorLook.look(.copy).badge != CursorLook.look(.link).badge)
    #expect(arrow.badge == nil)
  }

  @Test("the arrow's hot spot is its tip, near its box's top left, and the I-beam's its middle, down the box's middle")
  func hotSpots() {
    let arrow = CursorLook.look(.arrow).hotSpot
    #expect(arrow.x < 0.25 && arrow.y < 0.25)
    #expect(CursorLook.look(.iBeam).hotSpot.y == 0.5)
    #expect(CursorLook.look(.crosshair).hotSpot == CGPoint(x: 0.5, y: 0.5))
  }

  @Test("a badge sits on the symbol's foot and grows the box, the pointer's point staying on the symbol")
  func badgeLayout() throws {
    let symbol = CGSize(width: 18, height: 26)
    let badge = CGSize(width: 12, height: 12)
    let copy = CursorLook.look(.copy)
    let layout = CursorLook.layout(copy, symbol: symbol, badge: badge)
    let frame = try #require(layout.badge)
    #expect(layout.size == CGSize(width: 24, height: 32))
    #expect(frame.midX == symbol.width && frame.midY == symbol.height)
    let point = CGPoint(x: layout.anchor.x * layout.size.width, y: layout.anchor.y * layout.size.height)
    let tip = CGPoint(x: copy.hotSpot.x * symbol.width, y: copy.hotSpot.y * symbol.height)
    #expect(abs(point.x - tip.x) < 0.001 && abs(point.y - tip.y) < 0.001)
    let plain = CursorLook.layout(CursorLook.look(.arrow), symbol: symbol, badge: nil)
    #expect(plain == CursorLook.Layout(size: symbol, badge: nil, anchor: CursorLook.look(.arrow).hotSpot))
  }
}
