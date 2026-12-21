import AppKit
import EchoFront
import EchoWire
import Testing

@testable import EchoMac
@testable import EchoUI

/// What the person chooses while a zoom moves the picture, which typing keeps as theirs.
extension PicturePaneTypingTests {
  @Test("100% chosen while a zoom to type springs there stays the person's, so control given back keeps it")
  func actualChosenDuringZoomToType() async throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    #expect(await pane.started(StreamStarted(generation: 1, display: display.id, width: 1280, height: 720)))
    pane.zoomsToType = true
    pane.apply(controlling)
    pane.heard(try Focus.field(at: 0.9, 0.9))
    pane.input.typed()
    guard case .settling(_, _, _, .typing) = pane.zooms.phase else {
      Issue.record("no zoom to type on its way")
      return
    }
    pane.show(scale: .actual)
    pane.stepSettle(at: 10, after: .zero)
    #expect(pane.scale == .actual)
    pane.apply(watching)
    await pane.fitting?.value
    #expect(scales == [.actual])
    #expect(pane.scale == .actual)
  }

  @Test("a key typed while 100% the person chose springs there zooms nothing to type, the choice still theirs")
  func typingDuringChosenActual() async throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    #expect(await pane.started(StreamStarted(generation: 1, display: display.id, width: 1280, height: 720)))
    pane.zoomsToType = true
    pane.apply(controlling)
    pane.show(scale: .actual)
    guard case .settling(_, _, _, .hand) = pane.zooms.phase else {
      Issue.record("no spring to 100%")
      return
    }
    pane.heard(try Focus.field(at: 0.9, 0.9))
    pane.input.typed()
    #expect(scales.isEmpty)
    guard case .settling(_, _, _, .hand) = pane.zooms.phase else {
      Issue.record("the person's spring to 100% was taken over")
      return
    }
    pane.stepSettle(at: 10, after: .zero)
    pane.apply(watching)
    await pane.fitting?.value
    #expect(scales.isEmpty)
    #expect(pane.scale == .actual)
  }

  @Test("100% chosen over a zoom to type past it is the person's, so control given back keeps it")
  func actualChosenOverZoomToType() async throws {
    let pane = pane()
    defer { pane.end() }
    pane.zoomsToType = true
    pane.apply(controlling)
    pane.heard(try Focus.field(at: 0.5, 0.5, height: 12 / Double(display.pointHeight)))
    pane.input.typed()
    #expect(pane.zooms.zoom != .zoomed(1))
    pane.show(scale: .actual)
    #expect(pane.zooms.zoom == .zoomed(1))
    pane.apply(watching)
    await pane.fitting?.value
    #expect(scales == [.actual])
    #expect(pane.scale == .actual)
  }
}
