import AppKit
import EchoFront
import EchoWire
import Testing

@testable import EchoMac
@testable import EchoUI

/// A zoom under way as what shows changes under it, and as Fit or 100% is chosen again on its way.
extension PicturePaneZoomTests {
  @Test("a room that grows while a spring to Fit is on its way lands it on the room's new Fit with no jump")
  func roomGrowsDuringFitSpring() throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    pane.zoom(to: .zoomed(1), about: nil)
    pane.stepSettle(at: 10, after: .zero)
    pane.map.clicked()
    pane.stepSettle(at: 10.05, after: 10.04)
    pane.frame = NSRect(x: 0, y: 0, width: 1512, height: 950)
    pane.layoutSubtreeIfNeeded()
    var shown = pane.shownSize.width
    var time = 10.1
    while pane.settleLink != nil, time < 20 {
      shown = pane.shownSize.width
      pane.stepSettle(at: time, after: time - 0.016)
      time += 0.016
    }
    #expect(pane.laysOutFit)
    #expect(abs(pane.picture.frame.width - shown) < 4)
  }

  @Test("a screen of another scale under a pinch keeps the zoom it shows and the place under the fingers")
  func backingScaleUnderPinch() throws {
    let pane = pane()
    defer { pane.end() }
    pane.show(scale: .actual)
    pane.moveView(to: PaneZooming.centre)
    let point = CGPoint(x: 400, y: 300)
    pane.beginPinch(at: point, time: 0)
    pane.movePinch(0.5, time: 0.01)
    let value = try #require(pane.shownValue)
    let under = share(under: point, in: pane)
    pane.picture.setScale = 2
    pane.viewDidChangeBackingProperties()
    #expect(abs(try #require(pane.shownValue) - value) < 0.001)
    let after = share(under: point, in: pane)
    #expect(abs(after.x - under.x) < 0.002)
    #expect(abs(after.y - under.y) < 0.002)
  }

  @Test("Fit chosen again before the whole display's picture starts stays held at the edge of the picture showing")
  func fitAgainStaysHeld() async throws {
    let pane = try await reopenedShowingCrop(reduceMotion: false)
    defer { pane.end() }
    pane.map.clicked()
    #expect(pane.zooms.onward != nil)
    pane.stepSettle(at: 0.05, after: .zero)
    pane.map.clicked()
    #expect(pane.zooms.onward != nil)
    for time in [0.1, 0.2, 0.4, 2] where pane.settleLink != nil {
      pane.stepSettle(at: time, after: 0.09)
      let shown = try #require(pane.shownPart?.rect)
      #expect(MoveAsk.covers(shown, drawn: pane.placing.shownShare, whole: false))
    }
  }

  @Test("a zoom out let go on from the edge of the picture showing keeps the speed the picture moves at on the screen")
  func goesOnAtItsDrift() async throws {
    let pane = try await reopenedShowingCrop(reduceMotion: false, about: CGPoint(x: 0.3, y: 0.4))
    defer { pane.end() }
    pane.map.clicked()
    #expect(pane.zooms.onward != nil)
    let now = CACurrentMediaTime()
    pane.stepSettle(at: now, after: now - 0.05)
    let held = pane.zooms.phase
    let before = try #require(held.velocity(at: CACurrentMediaTime()).drift)
    pane.goOn()
    let after = try #require(pane.zooms.phase.velocity(at: .zero).drift)
    let later = try #require(held.velocity(at: CACurrentMediaTime()).drift)
    let across = min(before.x, later.x)...max(before.x, later.x)
    let down = min(before.y, later.y)...max(before.y, later.y)
    #expect(across.contains(after.x))
    #expect(down.contains(after.y))
  }

  @Test("a click on the map tells the visit Fit as the spring there sets off, not only once it rests")
  func fitToldAsItSetsOff() {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    pane.zoom(to: .zoomed(1), about: nil)
    pane.stepSettle(at: 10, after: .zero)
    #expect(standings.last?.scale == .actual)
    pane.map.clicked()
    #expect(pane.settleLink != nil)
    #expect(standings.last == .fit)
  }

  @Test("Fit chosen at 100% where Fit is larger than 100% comes back to Fit")
  func fitFromActualUnderFit() async throws {
    let pane = pane(reduceMotion: false, showing: small)
    defer { pane.end() }
    let asked = try #require(told.last)
    let started = StreamStarted(generation: 1, display: small.id, width: asked.width, height: asked.height)
    #expect(await pane.started(started))
    #expect(try #require(pane.fitValue) > 1)
    pane.show(scale: .actual)
    #expect(pane.zooms.laidOut == 1)
    pane.show(scale: .fit)
    pane.stepSettle(at: 10, after: .zero)
    #expect(pane.laysOutFit)
  }

  @Test("a spring to 100% a pinch turns back to Fit leaves the visit told Fit, which it had shown 100% for")
  func interruptedSpringTellsFit() async throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    let asked = try #require(told.last)
    let started = StreamStarted(generation: 1, display: display.id, width: asked.width, height: asked.height)
    #expect(await pane.started(started))
    let from = standings.count
    pane.show(scale: .actual)
    pane.stepSettle(at: 0.02, after: 0.01)
    pane.beginPinch(at: CGPoint(x: 400, y: 300), time: 1)
    pane.movePinch(-0.5, time: 1.01)
    pane.endPinch(time: 2)
    pane.stepSettle(at: 10, after: 2)
    #expect(pane.laysOutFit)
    #expect(standings.dropFirst(from).last == .fit)
  }
}
