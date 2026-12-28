import AppKit
import EchoFront
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoMac
@testable import EchoUI

/// Input while a zoom under way shows the picture at another size than it is laid out at: it lands where the picture
/// shows, and only on it.
extension PicturePaneZoomTests {
  // Where `point`, from the top left of what shows, is in the window, through which events reach the pane.
  private func inWindow(_ point: CGPoint, in pane: PicturePane) -> CGPoint {
    let clip = pane.scroller.contentView
    return clip.convert(CGPoint(x: clip.bounds.minX + point.x, y: clip.bounds.maxY - point.y), to: nil)
  }

  // A step of a mouse's wheel, or of a trackpad's gesture in `phase`, at `point` of the window.
  private func wheel(at point: CGPoint, phase: CGScrollPhase? = nil) throws -> NSEvent {
    let units: CGScrollEventUnit = phase == nil ? .line : .pixel
    let event = try #require(
      CGEvent(scrollWheelEvent2Source: nil, units: units, wheelCount: 1, wheel1: -2, wheel2: 0, wheel3: 0)
    )
    let screen = try #require(NSScreen.screens.first)
    event.location = CGPoint(x: point.x, y: screen.frame.height - point.y)
    if let phase {
      event.setIntegerValueField(.scrollWheelEventScrollPhase, value: Int64(phase.rawValue))
    }
    return try #require(NSEvent(cgEvent: event))
  }

  func withControl(_ test: (PicturePane, KeyWindow) throws -> Void) throws {
    let window = KeyWindow()
    let pane = pane(in: window)
    defer { pane.end() }
    pane.apply(PreviewStates.controlling)
    try #require(pane.picture.isTakingInput)
    try test(pane, window)
  }

  private func scrolls(since from: Int) -> Int {
    sent.all
      .dropFirst(from)
      .filter { if case .scroll = $0 { true } else { false } }
      .count
  }

  @Test("a part placed while a zoom shows the picture larger stands exactly where it is, on whole pixels once at rest")
  func partPlacedDuringZoom() throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    pane.beginPinch(at: CGPoint(x: 500, y: 300), time: 0)
    pane.movePinch(1, time: 0.01)
    let region = try #require(
      Region(
        x: Pointer.position(0.3337),
        y: Pointer.position(0.2771),
        width: Pointer.position(0.3),
        height: Pointer.position(0.3)
      )
    )
    pane.picture.placed = (region, CGSize(width: 900, height: 600))
    pane.picture.layoutSubtreeIfNeeded()
    let size = pane.picture.bounds.size
    let left = CGFloat(Pointer.share(region.x)) * size.width
    let foot = CGFloat(Pointer.share(region.y + region.height)) * size.height
    let frame = pane.picture.metalLayer.frame
    #expect(abs(frame.minX - left) < 0.001)
    #expect(abs(frame.minY - (size.height - foot)) < 0.001)
    pane.endPinch(time: 1)
    pane.stepSettle(at: 10, after: .zero)
    let rests = pane.picture.metalLayer.frame
    #expect(rests.minX == rests.minX.rounded())
    #expect(rests.minY == rests.minY.rounded())
  }

  @Test("a press where a pinch from Fit shows the picture past the view as laid out lands on the picture")
  func pressPastTheLaidOutView() throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    let clip = pane.scroller.contentView
    // A place on the bar beside the picture at Fit, which the pinch then fills.
    let bar = CGPoint(x: 4, y: pane.zoomRoom.height / 2)
    let inClip = CGPoint(x: clip.bounds.minX + bar.x, y: clip.bounds.maxY - bar.y)
    try #require(!pane.picture.frame.contains(inClip))
    pane.beginPinch(at: CGPoint(x: pane.zoomRoom.width / 2, y: bar.y), time: 0)
    pane.movePinch(0.3, time: 0.01)
    let point = pane.scroller.convert(inClip, from: clip)
    #expect(clip.hitTest(point) === pane.picture)
  }

  @Test("a wheel off the picture a pinch out leaves room beside scrolls nothing there, one on it does, to its end")
  func wheelOffThePicture() throws {
    try withControl { pane, _ in
      pane.show(scale: .actual)
      pane.beginPinch(at: CGPoint(x: pane.zoomRoom.width / 2, y: pane.zoomRoom.height / 2), time: 0)
      pane.movePinch(-0.9, time: 0.01)
      try #require(pane.shownSize.width < pane.zoomRoom.width - 8)
      let beside = inWindow(CGPoint(x: 3, y: pane.zoomRoom.height / 2), in: pane)
      let on = inWindow(CGPoint(x: pane.zoomRoom.width / 2, y: pane.zoomRoom.height / 2), in: pane)
      let from = sent.all.count
      pane.picture.scrollWheel(with: try wheel(at: beside))
      #expect(scrolls(since: from) == 0)
      pane.picture.scrollWheel(with: try wheel(at: on, phase: .began))
      pane.picture.scrollWheel(with: try wheel(at: beside, phase: .ended))
      #expect(scrolls(since: from) == 2)
    }
  }

  @Test("a press dragged out of the picture a pinch shows twice as large leaves it as far as it does at rest")
  func dragOutAsItShows() throws {
    try withControl { pane, window in
      let middle = CGPoint(x: pane.zoomRoom.width / 2, y: pane.zoomRoom.height / 2)
      pane.beginPinch(at: middle, time: 0)
      pane.movePinch(1, time: 0.01)
      try #require(pane.picture.shown.a > 1.6)
      pane.picture.mouseDown(with: try .mouse(.leftMouseDown, at: inWindow(middle, in: pane), in: window))
      let from = sent.all.count
      let out = inWindow(CGPoint(x: pane.zoomRoom.width + 12, y: middle.y), in: pane)
      pane.picture.mouseDragged(with: try .mouse(.leftMouseDragged, at: out, in: window))
      let told = sent.all
        .dropFirst(from)
        .contains { if case .draggedOut = $0 { true } else { false } }
      #expect(told)
    }
  }

  @Test("over the speaker, the map and the card the pointer goes nowhere, and a glide it began at the edge stops")
  func pointerOverEchosOwn() throws {
    try withControl { pane, window in
      var chrome = PreviewStates.controlling
      chrome.sound = SoundButtonState(look: .muted, label: "", value: "")
      chrome.transfer = PreviewStates.gettingPromised
      pane.pointerShape = .iBeam
      pane.apply(chrome)
      pane.show(scale: .actual)
      pane.layoutSubtreeIfNeeded()
      // Each where it stands nearest the picture's edge, in the band a glide begins in.
      let right = pane.bounds.maxX - ViewerLayout.soundInset - 1
      let speaker = CGPoint(x: right, y: pane.bounds.maxY - ViewerLayout.soundInset - ViewerLayout.soundButton / 2)
      let map = CGPoint(x: right, y: pane.map.frame.midY)
      let card = try #require(pane.cardFrame(in: pane))
      let edge = CGPoint(x: pane.bounds.maxX - 2, y: pane.bounds.midY)
      for place in [speaker, map, CGPoint(x: card.midX, y: card.minY + 1)] {
        pane.picture.mouseMoved(with: try .mouse(.mouseMoved, at: edge, in: window))
        #expect(pane.zooms.glides != nil)
        let from = sent.all.count
        pane.picture.mouseMoved(with: try .mouse(.mouseMoved, at: place, in: window))
        #expect(pane.zooms.glides == nil)
        #expect(sent.all.count == from)
        #expect(pane.picture.pointer(at: place) == .arrow)
      }
    }
  }
}
