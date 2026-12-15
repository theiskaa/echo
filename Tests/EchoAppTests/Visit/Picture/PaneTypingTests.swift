import CoreGraphics
import EchoFront
import EchoUI
import EchoWire
import Testing

@testable import EchoApp

struct PaneTypingTests {
  // A 5K display in a window where Fit shows its 13-point text at about 5 points, and 100% at 13.
  private let controllingAtFit = PaneTyping.Room(
    controlling: true,
    scale: .fit,
    fit: 0.42,
    actual: 1,
    points: CGSize(width: 2560, height: 1440)
  )

  private var controllingAtActual: PaneTyping.Room {
    var room = controllingAtFit
    room.scale = .actual
    return room
  }

  private func zooming(_ room: PaneTyping.Room) -> PaneTyping.Room {
    var room = room
    room.zoomsToType = true
    return room
  }

  // The focus of a field whose caret stands at a place, as shares of the display.
  private func focus(caretAt x: Double, _ y: Double, turn: UInt8 = 0) throws -> Focus {
    let caret = try #require(
      Region(x: Pointer.position(x), y: Pointer.position(y), width: 20, height: Pointer.position(0.02))
    )
    return Focus(window: nil, caret: caret, field: .text, turn: turn)
  }

  private func box(_ focus: Focus) throws -> CGRect {
    let caret = try #require(focus.caret)
    return CGRect(
      x: Pointer.share(caret.x),
      y: Pointer.share(caret.y),
      width: Pointer.share(caret.width),
      height: Pointer.share(caret.height)
    )
  }

  @Test("at 100% while controlling, the caret is kept in sight only while the person types")
  func followsWhileTyping() throws {
    var typing = PaneTyping()
    let field = try focus(caretAt: 0.9, 0.1)
    #expect(typing.heard(field, fenced: false, at: .seconds(1), in: controllingAtActual) == nil)
    #expect(typing.typed(at: .seconds(2), in: controllingAtActual) == nil)
    #expect(typing.heard(field, fenced: false, at: .seconds(2), in: controllingAtActual) == .keep(try box(field)))
    // Two seconds after the last key the caret moves by itself, and nothing follows it.
    #expect(typing.heard(field, fenced: false, at: .seconds(4), in: controllingAtActual) == nil)
  }

  @Test("the person moving the view stops the caret being followed until the next key they type")
  func handPauses() throws {
    var typing = PaneTyping()
    let field = try focus(caretAt: 0.9, 0.1)
    _ = typing.typed(at: .seconds(1), in: controllingAtActual)
    typing.handMoved(in: controllingAtActual)
    #expect(typing.heard(field, fenced: false, at: .seconds(1), in: controllingAtActual) == nil)
    _ = typing.typed(at: .seconds(2), in: controllingAtActual)
    #expect(typing.heard(field, fenced: false, at: .seconds(2), in: controllingAtActual) == .keep(try box(field)))
  }

  @Test("at Fit, or only watching, the caret is never followed")
  func onlyAtActualWhileControlling() throws {
    var typing = PaneTyping()
    let field = try focus(caretAt: 0.9, 0.1)
    var watching = controllingAtActual
    watching.controlling = false
    for room in [controllingAtFit, watching] {
      _ = typing.typed(at: .seconds(1), in: room)
      #expect(typing.heard(field, fenced: false, at: .seconds(1), in: room) == nil)
    }
  }

  @Test("a caret heard while another display is on its way is let be, and the one before stays")
  func fencedCaret() throws {
    var typing = PaneTyping()
    let before = try focus(caretAt: 0.2, 0.2)
    _ = typing.typed(at: .seconds(1), in: controllingAtActual)
    _ = typing.heard(before, fenced: false, at: .seconds(1), in: controllingAtActual)
    #expect(typing.heard(try focus(caretAt: 0.9, 0.9), fenced: true, at: .seconds(1), in: controllingAtActual) == nil)
    #expect(typing.caret == (try box(before)))
  }

  @Test("another display forgets the caret of the one before")
  func displayChanged() throws {
    var typing = PaneTyping()
    _ = typing.heard(try focus(caretAt: 0.2, 0.2), fenced: false, at: .seconds(1), in: controllingAtActual)
    typing.displayChanged()
    #expect(typing.caret == nil)
  }

  @Test("with Zoom to Type off, typing at Fit never zooms")
  func zoomOff() throws {
    var typing = PaneTyping()
    _ = typing.heard(try focus(caretAt: 0.9, 0.1), fenced: false, at: .seconds(1), in: controllingAtFit)
    #expect(typing.typed(at: .seconds(1), in: controllingAtFit) == nil)
  }

  @Test("with Zoom to Type on, the first key at Fit zooms to 100% about the caret, and the keys after it don't")
  func zoomsAboutTheCaret() throws {
    var typing = PaneTyping()
    let room = zooming(controllingAtFit)
    let field = try focus(caretAt: 0.9, 0.1)
    _ = typing.heard(field, fenced: false, at: .seconds(1), in: room)
    let caret = try box(field)
    #expect(typing.typed(at: .seconds(1), in: room) == .zoom(about: CGPoint(x: caret.midX, y: caret.midY)))
    #expect(typing.typed(at: .seconds(2), in: zooming(controllingAtActual)) == nil)
  }

  @Test("a window where the other Mac's text reads at Fit never zooms to type")
  func largeEnough() {
    var typing = PaneTyping()
    var room = zooming(controllingAtFit)
    room.fit = 0.7
    #expect(typing.typed(at: .seconds(1), in: room) == nil)
  }

  @Test("with no caret, the zoom stands about the place clicked just before, else the pointer, else the middle")
  func zoomsAboutTheClick() {
    var clicked = PaneTyping()
    clicked.clicked(CGPoint(x: 0.3, y: 0.7), at: .seconds(1))
    #expect(clicked.typed(at: .seconds(2), in: zooming(controllingAtFit)) == .zoom(about: CGPoint(x: 0.3, y: 0.7)))
    var pointed = PaneTyping()
    var room = zooming(controllingAtFit)
    room.pointer = CGPoint(x: 0.6, y: 0.4)
    #expect(pointed.typed(at: .seconds(1), in: room) == .zoom(about: CGPoint(x: 0.6, y: 0.4)))
    var nowhere = PaneTyping()
    #expect(nowhere.typed(at: .seconds(1), in: zooming(controllingAtFit)) == .zoom(about: CGPoint(x: 0.5, y: 0.5)))
  }

  @Test("giving control back comes back to Fit, and taking it again zooms with the first key again")
  func backToFit() {
    var typing = PaneTyping()
    #expect(typing.typed(at: .seconds(1), in: zooming(controllingAtFit)) != nil)
    #expect(typing.controlEnded() == .fit)
    #expect(typing.controlEnded() == nil)
    #expect(typing.typed(at: .seconds(2), in: zooming(controllingAtFit)) != nil)
  }

  @Test("choosing Fit ends the zoom to type there, so giving control back changes nothing")
  func choseFit() {
    var typing = PaneTyping()
    _ = typing.typed(at: .seconds(1), in: zooming(controllingAtFit))
    typing.chose(.fit, in: zooming(controllingAtActual))
    #expect(typing.controlEnded() == nil)
  }

  @Test("moving the view by hand keeps 100% as control is given back")
  func movedStays() {
    var typing = PaneTyping()
    _ = typing.typed(at: .seconds(1), in: zooming(controllingAtFit))
    typing.handMoved(in: zooming(controllingAtActual))
    #expect(typing.controlEnded() == nil)
  }

  @Test("turning Zoom to Type off comes back to Fit from a zoom to type that holds")
  func turnedOff() {
    var typing = PaneTyping()
    #expect(typing.zoomToTypeOff() == nil)
    _ = typing.typed(at: .seconds(1), in: zooming(controllingAtFit))
    #expect(typing.zoomToTypeOff() == .fit)
  }

  @Test("where the other Mac names no caret, a key typed soon after a click keeps a field's box about it in sight")
  func keepsTheClick() {
    var typing = PaneTyping()
    typing.clicked(CGPoint(x: 0.5, y: 0.5), at: .seconds(1))
    let width = ClickAim.field.width / 2560
    let height = ClickAim.field.height / 1440
    let expected = CGRect(x: 0.5 - width / 2, y: 0.5 - height / 2, width: width, height: height)
      .intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
    #expect(typing.typed(at: .seconds(2), in: controllingAtActual) == .keep(expected))
    var late = PaneTyping()
    late.clicked(CGPoint(x: 0.5, y: 0.5), at: .seconds(1))
    #expect(late.typed(at: .seconds(1) + ClickAim.within + .seconds(1), in: controllingAtActual) == nil)
  }

  @Test("focus is wanted while controlling at 100%, or at Fit with Zoom to Type on, and never while watching")
  func wantsFocus() {
    var watching = zooming(controllingAtActual)
    watching.controlling = false
    #expect(PaneTyping.wantsFocus(controllingAtActual))
    #expect(!PaneTyping.wantsFocus(controllingAtFit))
    #expect(PaneTyping.wantsFocus(zooming(controllingAtFit)))
    #expect(!PaneTyping.wantsFocus(watching))
  }
}
