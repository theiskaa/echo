import Testing

@testable import EchoHost

struct DragPressTests {
  @Test("a press is held from the button going down until it goes up, or everything is let go")
  func heldUntilUp() {
    var press = DragPress()
    #expect(press.pressed(stops: 0, held: 1) == nil)
    press.down(count: 7, stops: 0, number: 1)
    #expect(press.pressed(stops: 0, held: 1) == 7)
    press.up()
    #expect(press.pressed(stops: 0, held: 1) == nil)
  }

  @Test("a press made before input last stopped being taken is no longer the viewer's")
  func forgottenOnceInputStops() {
    var press = DragPress()
    press.down(count: 7, stops: 0, number: 1)
    #expect(press.pressed(stops: 1, held: 1) == nil)
  }

  @Test("a press is good for one offer")
  func oneOffer() {
    var press = DragPress()
    press.down(count: 7, stops: 0, number: 1)
    press.offered()
    #expect(press.pressed(stops: 0, held: 1) == nil)
  }

  @Test("a press this Mac never posted, or no longer holds, is not the viewer's")
  func onlyThePressHeldHere() {
    var press = DragPress()
    press.down(count: 7, stops: 0, number: 2)
    #expect(press.pressed(stops: 0, held: nil) == nil)
    #expect(press.pressed(stops: 0, held: 1) == nil)
    #expect(press.pressed(stops: 0, held: 2) == 7)
  }
}
