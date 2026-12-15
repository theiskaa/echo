import AppKit
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoApp
@testable import EchoHost
@testable import EchoLink
@testable import EchoUI

@MainActor
final class PicturePaneTypingTests {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))
  private let clock = ManualClock()
  // A 5K display: at Fit in the pane its 13-point text shows at about 5 points.
  private let display = DisplayInfo(
    id: 1,
    name: "Studio Display",
    pixelWidth: 5120,
    pixelHeight: 2880,
    pointWidth: 2560,
    pointHeight: 1440
  )
  private let other = DisplayInfo(
    id: 2,
    name: "Built-in Retina Display",
    pixelWidth: 3024,
    pixelHeight: 1964,
    pointWidth: 1512,
    pointHeight: 982
  )
  // What the pane asked the visit for, Fit or 100%, and whether it wanted focus, in turn.
  private var scales: [ViewerScale] = []
  private var focusWanted: [Bool] = []

  isolated deinit {
    pasteboard.releaseGlobally()
  }

  // A pane whose visit takes Fit or 100% as the window's controls do, showing it on the pane at once.
  private func pane(reduceMotion: Bool = true) -> PicturePane {
    var events = PaneEvents.none
    var made: PicturePane?
    events.event = { [weak self] event in
      if case .scale(let scale) = event {
        self?.scales.append(scale)
        made?.show(scale: scale)
      }
    }
    let pane = PicturePane(
      preferences: Preferences(PreferenceStore.inMemory()),
      leftOut: HiddenWindows(),
      events: events,
      window: .none,
      clock: clock,
      reduceMotion: { reduceMotion }
    )
    made = pane
    pane.frame = NSRect(x: 0, y: 0, width: 1084, height: 664)
    pane.focusWanted = { [weak self] in self?.focusWanted.append($0) }
    pane.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { _ in })
    pane.show(display: display)
    return pane
  }

  private var controlling: ViewerChromeState {
    PreviewStates.controlling
  }

  private var watching: ViewerChromeState {
    var chrome = PreviewStates.controlling
    chrome.mode = .watching
    return chrome
  }

  private func field(at x: Double, _ y: Double) throws -> Focus {
    let caret = try #require(
      Region(x: Pointer.position(x), y: Pointer.position(y), width: 20, height: Pointer.position(0.02))
    )
    return Focus(window: nil, caret: caret, field: .text, turn: 0)
  }

  @Test("typing at 100% while controlling moves what shows to keep the caret in sight, at once with Reduce Motion")
  func keepsTheCaret() throws {
    let pane = pane()
    pane.apply(controlling)
    pane.show(scale: .actual)
    let before = pane.scroller.contentView.bounds
    let far = try field(at: 0.9, 0.9)
    let caret = try #require(far.caret)
    let box = CGRect(
      x: Pointer.share(caret.x),
      y: Pointer.share(caret.y),
      width: Pointer.share(caret.width),
      height: Pointer.share(caret.height)
    )
    let expected = try #require(CaretClip.origin(keeping: box, shown: before, picture: pane.picture.frame.size))
    pane.input.typed()
    pane.heard(far)
    #expect(pane.scroller.contentView.bounds.origin == expected)
  }

  @Test("without Reduce Motion the view sets off on the follow spring towards the caret")
  func springs() throws {
    let pane = pane(reduceMotion: false)
    pane.apply(controlling)
    pane.show(scale: .actual)
    pane.input.typed()
    pane.heard(try field(at: 0.9, 0.9))
    #expect(pane.caretScroll.target != nil)
    pane.caretScroll.stop()
  }

  @Test("a caret heard while another display is on its way never moves the view")
  func fenced() throws {
    let pane = pane()
    pane.placesInput = { false }
    pane.apply(controlling)
    pane.show(scale: .actual)
    let before = pane.scroller.contentView.bounds.origin
    pane.input.typed()
    pane.heard(try field(at: 0.9, 0.9))
    #expect(pane.scroller.contentView.bounds.origin == before)
  }

  @Test("focus is wanted while controlling at 100%, and no longer at Fit or once the visit ends")
  func focusFollowsTheRoom() {
    let pane = pane()
    pane.apply(controlling)
    #expect(focusWanted.isEmpty)
    pane.show(scale: .actual)
    #expect(focusWanted == [true])
    pane.show(scale: .fit)
    #expect(focusWanted == [true, false])
    pane.zoomsToType = true
    #expect(focusWanted == [true, false, true])
    pane.end()
    #expect(focusWanted == [true, false, true, false])
  }

  @Test("with Zoom to Type on, the first key at Fit asks for 100% about the caret, and giving control back for Fit")
  func zoomsToType() async throws {
    let pane = pane()
    pane.zoomsToType = true
    pane.apply(controlling)
    pane.heard(try field(at: 0.9, 0.9))
    pane.input.typed()
    #expect(scales == [.actual])
    #expect(pane.scale == .actual)
    // The caret's place stands in the middle of what shows, kept on the picture: here its bottom right corner.
    let shown = pane.scroller.contentView.bounds
    let picture = pane.picture.frame.size
    #expect(shown.maxX == picture.width)
    #expect(shown.minY == 0)
    pane.input.typed()
    #expect(scales == [.actual])
    pane.apply(watching)
    await eventually { self.scales == [.actual, .fit] }
    #expect(pane.scale == .fit)
  }

  @Test("with Zoom to Type off, typing at Fit keeps Fit")
  func zoomOff() throws {
    let pane = pane()
    pane.apply(controlling)
    pane.heard(try field(at: 0.9, 0.9))
    pane.input.typed()
    #expect(scales.isEmpty)
    #expect(pane.scale == .fit)
  }

  @Test("Fit chosen while zoomed to type ends it there, and turning Zoom to Type off comes back from one that holds")
  func endsAtFit() async throws {
    let pane = pane()
    pane.zoomsToType = true
    pane.apply(controlling)
    pane.input.typed()
    pane.show(scale: .fit)
    pane.apply(watching)
    pane.apply(controlling)
    pane.input.typed()
    #expect(scales == [.actual, .actual])
    pane.zoomsToType = false
    #expect(scales == [.actual, .actual, .fit])
  }

  @Test("another display shown forgets the caret of the one before")
  func otherDisplay() throws {
    let pane = pane()
    pane.apply(controlling)
    pane.show(scale: .actual)
    pane.heard(try field(at: 0.9, 0.9))
    #expect(pane.typing.caret != nil)
    pane.show(display: other)
    #expect(pane.typing.caret == nil)
  }
}
