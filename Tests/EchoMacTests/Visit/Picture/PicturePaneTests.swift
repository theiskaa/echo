import AppKit
import EchoFront
import EchoFrontTestSupport
import EchoTestSupport
import EchoViewer
import EchoWire
import SwiftUI
import Testing

@testable import EchoHost
@testable import EchoLink
@testable import EchoMac
@testable import EchoUI

@MainActor
struct PicturePaneTests {
  private let choices = PreferenceStore.inMemory()
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))
  private let wide = DisplayInfo.retina(id: 1, name: "W", width: 1728, height: 1117)
  private let display = DisplayInfo.retina(id: 1, name: "D", width: 1512, height: 982)

  // A pane in no window, at `scale` of this Mac's pixels for each point whichever screen is main.
  private func pane(scale: CGFloat = 1, _ told: @escaping (Viewport) -> Void = { _ in }) throws -> PicturePane {
    var events = PaneEvents.none
    events.resized = told
    let pane = PicturePane.bare(Preferences(choices), events: events)
    pane.frame = NSRect(x: 0, y: 0, width: 1084, height: 664)
    pane.picture.setScale = scale
    return pane
  }

  private func input() -> VisitInput {
    VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { _ in }
  }

  @Test("a visit shows the pane, and its end hides it and forgets the display")
  func lifecycle() throws {
    let pane = try pane()
    #expect(pane.isHidden)
    pane.begin(input())
    #expect(!pane.isHidden)
    pane.show(display: display)
    #expect(pane.display == display)
    pane.end()
    #expect(pane.isHidden)
    #expect(pane.display == nil)
  }

  @Test("a speaker hidden in a pause keeps its look, and once its visit ends it rests, so none pulses on after it")
  func speakerRests() throws {
    let pane = try pane()
    pane.begin(input())
    var chrome = VisitShown.officeChrome(.connected(Watching(name: "Office")))
    chrome.sound = SoundButtonState(look: .starting, label: "Mute Office", value: "Starting")
    pane.apply(chrome)
    let speaker = try #require(pane.subviews.compactMap { $0 as? SoundButtonView }.first)
    let drawn = try #require(speaker.subviews.first as? NSHostingView<SoundButton>)
    chrome.sound = nil
    pane.apply(chrome)
    #expect(speaker.isHidden)
    #expect(drawn.rootView.state.look == .starting)
    pane.end()
    #expect(drawn.rootView.state.look == .muted)
  }

  @Test("the next visit tells its viewport afresh, though it is the same as the last visit's")
  func nextVisit() throws {
    var told: [Viewport] = []
    let pane = try pane { told.append($0) }
    pane.begin(input())
    pane.show(display: display)
    pane.end()
    pane.begin(input())
    pane.show(display: display)
    #expect(told.count == 2)
    #expect(told.first == told.last)
  }

  @Test("the viewport told ahead for a room is the one the pane tells once it has that room, so it is told once")
  func toldAhead() throws {
    var told: [Viewport] = []
    let pane = try pane { told.append($0) }
    pane.begin(input())
    pane.show(display: wide)
    pane.holdReports(.fullScreen)
    let room = NSRect(x: 0, y: 0, width: 1512, height: 950)
    pane.tellAhead(room: room.size)
    pane.frame = room
    pane.layoutSubtreeIfNeeded()
    pane.releaseReports(.fullScreen)
    // Fit for 3456 × 2234 in 1512 × 950 points is 1470 × 950, in the pane's pixels: 2940 × 1900 at 2×.
    let scale = pane.picture.scale.factor
    #expect(told.count == 2)
    #expect(told.last == Viewport(display: 1, width: UInt32(1470 * scale), height: UInt32(950 * scale)))
  }

  @Test(
    "at 100% full screen coming and going asks once for what shows there, never past the display's pixels",
    arguments: [1, 2]
  )
  func actualAsksWhatShows(scale: CGFloat) throws {
    let display = display.scaled(by: scale)
    var told: [Viewport] = []
    let pane = try pane(scale: scale) { told.append($0) }
    pane.begin(input())
    pane.show(display: display)
    pane.wholeFirst.drew(nil)
    pane.show(scale: .actual)
    for room in [NSRect(x: 0, y: 0, width: 1512, height: 950), NSRect(x: 0, y: 0, width: 1084, height: 664)] {
      let before = told.count
      pane.holdReports(.fullScreen)
      pane.tellAhead(room: room.size)
      pane.frame = room
      pane.layoutSubtreeIfNeeded()
      #expect(told.count == before)
      pane.releaseReports(.fullScreen)
      #expect(told.count <= before + 1)
    }
    let last = try #require(told.last)
    #expect(last.region != nil)
    #expect(last.width <= display.pixelWidth)
    #expect(last.height <= display.pixelHeight)
  }

  @Test("a visit's picture shows only once every picture running here has left its window out")
  func pictureWaitsForLeftOut() async throws {
    let hidden = HiddenWindows()
    let running = hidden.watch {}
    hidden.left(out: [], by: running)
    let window = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
    var shown = PaneWindow.none
    shown.window = { window }
    let pane = PicturePane(
      preferences: Preferences(choices),
      leftOut: hidden,
      events: .none,
      window: shown,
      heldFlags: { _ in [] }
    )
    pane.begin(input())
    await eventually { hidden.waiting == 1 }
    #expect(pane.metalLayer.opacity == 0)
    hidden.left(out: [UInt32(window.windowNumber)], by: running)
    await eventually { pane.metalLayer.opacity == 1 }
    #expect(pane.metalLayer.opacity == 1)
    pane.end()
  }
}
