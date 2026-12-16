import AppKit
import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoViewer
import Foundation
import Testing

@testable import EchoApp
@testable import EchoLink

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct VisitSurfacePaneTests {
  // The open Mac's still on its page, at two pixels a point.
  private let tile = CGSize(width: 416, height: 260)
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))

  @Test("the open Mac's still is of whichever picture the pane drew last, and goes with it as the visit ends")
  func stillGoesWithVisit() async throws {
    let pane = PicturePane.bare(Preferences(PreferenceStore.inMemory()))
    let drawn = DrawnPicture()
    let still = LiveStill(of: drawn, clock: ManualClock())
    let surface = VisitSurface.pane(pane, keeping: drawn, still: still)
    surface.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { _ in })
    drawn.drew(try StandInPicture.macBook(), PictureTag(generation: 3, frame: 1, qp: 22))
    still.fit(tile)
    still.want(.fresh(every: HomeLive.beat))
    await eventually { still.layer.contents != nil }
    surface.end()
    #expect(still.layer.contents == nil)
    #expect(drawn.last().image == nil)
  }
}
