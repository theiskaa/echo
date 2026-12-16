import AppKit
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoApp
@testable import EchoHost
@testable import EchoLink

@MainActor
struct PointerShapeCursorTests {
  private let kinds = UInt8.min...UInt8.max
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))

  init() {
    // AppKit's cursors have their images only once the app exists, as it always does in Echo.
    _ = NSApplication.shared
  }

  @Test("each shape the other Mac sends is shown with the cursor that Mac reads as that shape")
  func roundTrip() {
    let shapes = kinds.compactMap(PointerShape.init(rawValue:))
    #expect(shapes.count == 16)
    for shape in shapes {
      #expect(PointerShapes.shape(of: shape.cursor) == shape)
    }
  }

  @Test("the pointer takes the other Mac's shape only while input is taken, and is the arrow otherwise")
  func shownWhileTakingInput() {
    let picture = PictureView(events: .none, shortcut: { .standard }, window: { nil })
    picture.pointerShape = .iBeam
    #expect(picture.shownPointer == .arrow)
    picture.isTakingInput = true
    #expect(picture.shownPointer == .iBeam)
    picture.pointerShape = .pointingHand
    #expect(picture.shownPointer == .pointingHand)
    picture.isTakingInput = false
    #expect(picture.shownPointer == .arrow)
  }

  @Test("the shape the visit hears reaches the pane, and the arrow comes back as the visit ends and the next begins")
  func paneKeepsTheVisitsShape() throws {
    let pane = PicturePane.bare(Preferences(PreferenceStore.inMemory()))
    let drawn = DrawnPicture()
    let surface = VisitSurface.pane(pane, keeping: drawn, still: LiveStill(of: drawn, clock: ManualClock()))
    let input = VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { _ in }
    surface.begin(input)
    let shapes = try #require(surface.pointerShape)
    shapes(.resizeLeftRight)
    #expect(pane.pointerShape == .resizeLeftRight)
    surface.end()
    #expect(pane.pointerShape == .arrow)
    shapes(.iBeam)
    surface.begin(input)
    #expect(pane.pointerShape == .arrow)
  }
}
