import CoreGraphics
import EchoFront
import EchoUI
import EchoWire
import Testing

@testable import EchoApp

struct PaneTypingTests {
  // A 5K display, its input going there at Fit.
  private let controllingAtFit = PaneTyping.Room(
    controlling: true,
    scale: .fit,
    points: CGSize(width: 2560, height: 1440)
  )
  // A window whose Fit shows the display at 42% of 100%.
  private let small: CGFloat = 0.42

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

  // The focus of a field whose caret stands at a place, `height` tall, all as shares of the display.
  private func focus(caretAt x: Double, _ y: Double, height: Double = 0.02, turn: UInt8 = 0) throws -> Focus {
    let caret = try #require(
      Region(x: Pointer.position(x), y: Pointer.position(y), width: 20, height: Pointer.position(height))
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

  // The zoom that shows the text of `focus`'s caret as the display's 13-point text shows at 100%.
  private func readable(_ focus: Focus) throws -> PictureZoom {
    .zoomed(TypingZoom.lineCaret / (try box(focus).height * 1440))
  }

  // A key typed at `now` in `room`, in a small window unless `fit` says, with the pointer nowhere over the picture.
  private func type(
    _ typing: inout PaneTyping,
    at now: Duration,
    in room: PaneTyping.Room,
    fit: CGFloat? = nil,
    fenced: Bool = false
  ) -> PaneTyping.Step? {
    typing.typed(at: now, in: room, fenced: fenced) {
      fit ?? small
    } pointer: {
      nil
    }
  }

  @Test("at 100% while controlling, the caret is kept in sight only while the person types")
  func followsWhileTyping() throws {
    var typing = PaneTyping()
    let field = try focus(caretAt: 0.9, 0.1)
    #expect(typing.heard(field, at: .seconds(1), in: controllingAtActual) == nil)
    #expect(type(&typing, at: .seconds(2), in: controllingAtActual) == .keep(try box(field)))
    #expect(typing.heard(field, at: .seconds(2), in: controllingAtActual) == .keep(try box(field)))
    // Two seconds after the last key the caret moves by itself, and nothing follows it.
    #expect(typing.heard(field, at: .seconds(4), in: controllingAtActual) == nil)
  }

  @Test("the person moving the view stops the caret being followed, and the next key keeps the caret known in sight")
  func handPauses() throws {
    var typing = PaneTyping()
    let field = try focus(caretAt: 0.9, 0.1)
    _ = type(&typing, at: .seconds(1), in: controllingAtActual)
    _ = typing.heard(field, at: .seconds(1), in: controllingAtActual)
    typing.handMoved()
    #expect(typing.heard(field, at: .seconds(1), in: controllingAtActual) == nil)
    #expect(type(&typing, at: .seconds(2), in: controllingAtActual) == .keep(try box(field)))
  }

  @Test("scrolling the other Mac pauses following until a key, and a zoom to type still comes back to Fit")
  func scrollThere() throws {
    var typing = PaneTyping()
    let field = try focus(caretAt: 0.9, 0.1)
    _ = typing.heard(field, at: .seconds(1), in: zooming(controllingAtFit))
    #expect(type(&typing, at: .seconds(1), in: zooming(controllingAtFit)) != nil)
    typing.scrolledThere()
    #expect(typing.heard(field, at: .seconds(1), in: zooming(controllingAtActual)) == nil)
    #expect(typing.controlEnded() == .fit)
  }

  @Test("at Fit, or only watching, the caret is never followed")
  func onlyAtActualWhileControlling() throws {
    var typing = PaneTyping()
    let field = try focus(caretAt: 0.9, 0.1)
    var watching = controllingAtActual
    watching.controlling = false
    for room in [controllingAtFit, watching] {
      _ = type(&typing, at: .seconds(1), in: room)
      #expect(typing.heard(field, at: .seconds(1), in: room) == nil)
    }
  }

  @Test("another display forgets the caret of the one before, and a zoom to type comes back to Fit")
  func displayChanged() throws {
    var typing = PaneTyping()
    _ = typing.heard(try focus(caretAt: 0.2, 0.2), at: .seconds(1), in: zooming(controllingAtFit))
    _ = type(&typing, at: .seconds(1), in: zooming(controllingAtFit))
    #expect(typing.displayChanged() == .fit)
    #expect(typing.caret == nil)
    #expect(!typing.zoomHolds)
    #expect(typing.controlEnded() == nil)
  }

  @Test("100% the person chose during a zoom to type stays as the display changes")
  func chosenActualStays() {
    var typing = PaneTyping()
    _ = type(&typing, at: .seconds(1), in: zooming(controllingAtFit))
    typing.chose(.actual, fit: small)
    #expect(typing.displayChanged() == nil)
  }

  @Test("with Zoom to Type off, typing at Fit never zooms, and turned on later the next key does")
  func zoomOffThenOn() throws {
    var typing = PaneTyping()
    _ = typing.heard(try focus(caretAt: 0.9, 0.1), at: .seconds(1), in: controllingAtFit)
    #expect(type(&typing, at: .seconds(1), in: controllingAtFit) == nil)
    #expect(type(&typing, at: .seconds(2), in: zooming(controllingAtFit)) != nil)
  }

  @Test("a key in a window whose Fit is under a fifth short of 100% doesn't zoom, and one after the window shrank does")
  func shrankWindow() {
    var typing = PaneTyping()
    #expect(type(&typing, at: .seconds(1), in: zooming(controllingAtFit), fit: 0.85) == nil)
    let middle = CGPoint(x: 0.5, y: 0.5)
    #expect(type(&typing, at: .seconds(2), in: zooming(controllingAtFit)) == .zoom(to: .zoomed(1), about: middle))
  }

  @Test("a key at a Fit a little past 60% zooms to type, with no step there")
  func noStepAtSixty() {
    var typing = PaneTyping()
    let step = type(&typing, at: .seconds(1), in: zooming(controllingAtFit), fit: 0.7)
    #expect(step == .zoom(to: .zoomed(1), about: CGPoint(x: 0.5, y: 0.5)))
  }

  @Test("the caret's height sizes the zoom to type, and a caret too short or too tall is taken for 13-point text's")
  func caretSizes() throws {
    let sized: [(Double, PictureZoom?)] = [(12, nil), (24, nil), (9, nil), (4, .zoomed(1)), (100, .zoomed(1))]
    for (points, wanted) in sized {
      var typing = PaneTyping()
      let field = try focus(caretAt: 0.5, 0.5, height: points / 1440)
      _ = typing.heard(field, at: .seconds(1), in: zooming(controllingAtFit))
      let caret = try box(field)
      let step = type(&typing, at: .seconds(1), in: zooming(controllingAtFit))
      #expect(step == .zoom(to: try wanted ?? readable(field), about: CGPoint(x: caret.midX, y: caret.midY)))
    }
    var large = PaneTyping()
    _ = large.heard(try focus(caretAt: 0.5, 0.5, height: 40.0 / 1440), at: .seconds(1), in: zooming(controllingAtFit))
    #expect(type(&large, at: .seconds(1), in: zooming(controllingAtFit)) == nil)
  }

  @Test("with Zoom to Type on, the first key at Fit zooms about the caret, and the keys after it don't")
  func zoomsAboutTheCaret() throws {
    var typing = PaneTyping()
    let room = zooming(controllingAtFit)
    let field = try focus(caretAt: 0.9, 0.1)
    _ = typing.heard(field, at: .seconds(1), in: room)
    let caret = try box(field)
    let about = CGPoint(x: caret.midX, y: caret.midY)
    #expect(type(&typing, at: .seconds(1), in: room) == .zoom(to: try readable(field), about: about))
    #expect(type(&typing, at: .seconds(2), in: zooming(controllingAtActual)) == .keep(caret))
  }

  @Test("while another display is on its way a key neither zooms nor moves the view")
  func fencedKey() {
    var typing = PaneTyping()
    #expect(type(&typing, at: .seconds(1), in: zooming(controllingAtFit), fenced: true) == nil)
  }

  @Test("with no caret, the zoom stands about the place clicked just before, else the pointer, else the middle")
  func zoomsAboutTheClick() {
    var clicked = PaneTyping()
    clicked.clicked(CGPoint(x: 0.3, y: 0.7), at: .seconds(1))
    let click = CGPoint(x: 0.3, y: 0.7)
    #expect(type(&clicked, at: .seconds(2), in: zooming(controllingAtFit)) == .zoom(to: .zoomed(1), about: click))
    var pointed = PaneTyping()
    let place = pointed.typed(at: .seconds(1), in: zooming(controllingAtFit)) {
      small
    } pointer: {
      CGPoint(x: 0.6, y: 0.4)
    }
    #expect(place == .zoom(to: .zoomed(1), about: CGPoint(x: 0.6, y: 0.4)))
    var nowhere = PaneTyping()
    let middle = CGPoint(x: 0.5, y: 0.5)
    #expect(type(&nowhere, at: .seconds(1), in: zooming(controllingAtFit)) == .zoom(to: .zoomed(1), about: middle))
  }

  @Test("the sizes are measured only while a key may zoom to type, and the pointer only for where it stands")
  func measuresOnlyWhenNeeded() throws {
    var typing = PaneTyping()
    var measured = 0
    var pointed = 0
    let read = { (room: PaneTyping.Room) in
      _ = typing.typed(at: .seconds(1), in: room) {
        measured += 1
        return small
      } pointer: {
        pointed += 1
        return nil
      }
    }
    read(controllingAtFit)
    read(controllingAtActual)
    #expect(measured == 0)
    _ = typing.heard(try focus(caretAt: 0.9, 0.1), at: .seconds(1), in: zooming(controllingAtFit))
    read(zooming(controllingAtFit))
    #expect(measured == 1)
    #expect(pointed == 0)
    _ = typing.controlEnded()
    read(zooming(controllingAtFit))
    #expect(measured == 2)
    #expect(pointed == 1)
  }

  @Test("a press elsewhere forgets the caret, a report of it from before the press is let be, and a new one counts")
  func pressForgetsTheCaret() throws {
    var typing = PaneTyping()
    let before = try focus(caretAt: 0.9, 0.1)
    _ = typing.heard(before, at: .seconds(1), in: controllingAtActual)
    typing.clicked(CGPoint(x: 0.2, y: 0.8), at: .seconds(2))
    #expect(typing.caret == nil)
    _ = typing.heard(before, at: .seconds(2), in: controllingAtActual)
    #expect(typing.caret == nil)
    let after = try focus(caretAt: 0.2, 0.8, turn: 1)
    _ = typing.heard(after, at: .seconds(2), in: controllingAtActual)
    #expect(typing.caret == (try box(after)))
  }

  @Test("the zoom stands about the place pressed after the caret, not the caret before it")
  func zoomsAboutTheNewerPress() throws {
    var typing = PaneTyping()
    _ = typing.heard(try focus(caretAt: 0.9, 0.1), at: .seconds(1), in: zooming(controllingAtFit))
    typing.clicked(CGPoint(x: 0.2, y: 0.8), at: .seconds(2))
    let press = CGPoint(x: 0.2, y: 0.8)
    #expect(type(&typing, at: .seconds(3), in: zooming(controllingAtFit)) == .zoom(to: .zoomed(1), about: press))
  }

  @Test("focus no longer asked for forgets the caret")
  func focusStopped() throws {
    var typing = PaneTyping()
    _ = typing.heard(try focus(caretAt: 0.9, 0.1), at: .seconds(1), in: controllingAtActual)
    typing.focusStopped()
    #expect(typing.caret == nil)
  }

  @Test("giving control back comes back to Fit, and taking it again zooms with the first key again")
  func backToFit() {
    var typing = PaneTyping()
    #expect(type(&typing, at: .seconds(1), in: zooming(controllingAtFit)) != nil)
    #expect(typing.controlEnded() == .fit)
    #expect(typing.controlEnded() == nil)
    #expect(type(&typing, at: .seconds(2), in: zooming(controllingAtFit)) != nil)
  }

  @Test(
    "giving control back forgets the caret and the keys typed, so the caret moving after control is taken again stays"
  )
  func controlEndedForgets() throws {
    var typing = PaneTyping()
    let field = try focus(caretAt: 0.9, 0.1)
    _ = type(&typing, at: .seconds(1), in: controllingAtActual)
    _ = typing.heard(field, at: .seconds(1), in: controllingAtActual)
    #expect(typing.controlEnded() == nil)
    #expect(typing.caret == nil)
    #expect(typing.heard(field, at: .seconds(1), in: controllingAtActual) == nil)
  }

  @Test("choosing Fit ends the zoom to type there, and no key zooms again until control is taken again")
  func choseFit() {
    var typing = PaneTyping()
    _ = type(&typing, at: .seconds(1), in: zooming(controllingAtFit))
    typing.chose(.fit, fit: small)
    #expect(typing.controlEnded() == nil)
    _ = type(&typing, at: .seconds(2), in: zooming(controllingAtFit))
    typing.chose(.fit, fit: small)
    #expect(type(&typing, at: .seconds(3), in: zooming(controllingAtFit)) == nil)
    typing.controlTaken()
    #expect(type(&typing, at: .seconds(4), in: zooming(controllingAtFit)) != nil)
  }

  @Test("moving the view by hand keeps 100% as control is given back")
  func movedStays() {
    var typing = PaneTyping()
    _ = type(&typing, at: .seconds(1), in: zooming(controllingAtFit))
    typing.handMoved()
    #expect(typing.controlEnded() == nil)
  }

  @Test("turning Zoom to Type off comes back to Fit from a zoom to type that holds")
  func turnedOff() {
    var typing = PaneTyping()
    #expect(typing.zoomToTypeOff() == nil)
    _ = type(&typing, at: .seconds(1), in: zooming(controllingAtFit))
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
    #expect(type(&typing, at: .seconds(2), in: controllingAtActual) == .keep(expected))
    var late = PaneTyping()
    late.clicked(CGPoint(x: 0.5, y: 0.5), at: .seconds(1))
    #expect(type(&late, at: .seconds(1) + ClickAim.within + .seconds(1), in: controllingAtActual) == nil)
  }

  @Test("focus is wanted while input goes to the other Mac at 100%, or at Fit with Zoom to Type on, and never else")
  func wantsFocus() {
    var away = zooming(controllingAtActual)
    away.controlling = false
    #expect(PaneTyping.wantsFocus(controllingAtActual))
    #expect(!PaneTyping.wantsFocus(controllingAtFit))
    #expect(PaneTyping.wantsFocus(zooming(controllingAtFit)))
    #expect(!PaneTyping.wantsFocus(away))
  }
}
