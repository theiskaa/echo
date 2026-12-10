import CoreGraphics
import EchoWire
import Testing

@testable import EchoMobile

struct CursorLookTests {
  @Test("every pointer shape has a look in its symbol's box, the arrow standing in where there is no symbol")
  func everyShape() throws {
    let shapes = (1...16)
      .compactMap(PointerShape.init(rawValue:))
    #expect(shapes.count == 16)
    for shape in shapes {
      let look = CursorLook.look(shape)
      #expect(!look.symbol.isEmpty)
      #expect(look.hotSpot.x >= 0 && look.hotSpot.x <= 1 && look.hotSpot.y >= 0 && look.hotSpot.y <= 1)
    }
    #expect(CursorLook.look(.copy) == CursorLook.look(.arrow))
    #expect(CursorLook.look(.link) == CursorLook.look(.arrow))
  }

  @Test("the arrow's hot spot is its tip, near its box's top left, and the I-beam's its middle, down the box's middle")
  func hotSpots() {
    let arrow = CursorLook.look(.arrow).hotSpot
    #expect(arrow.x < 0.25 && arrow.y < 0.25)
    #expect(CursorLook.look(.iBeam).hotSpot.y == 0.5)
    #expect(CursorLook.look(.crosshair).hotSpot == CGPoint(x: 0.5, y: 0.5))
  }
}
