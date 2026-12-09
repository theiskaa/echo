import CoreGraphics
import EchoFront
import EchoUI
import EchoViewer
import EchoWire
import Observation
import QuartzCore

/// Where every visit's picture shows on this device, as the Mac's picture pane is there: the layer the picture is
/// drawn into, which ``StageView`` hosts and which outlives each visit, as a visit draws into it through one renderer
/// for all its reconnects; the picture's shape and Fit or 100%, as the visit last said; and what the Mac is told of the
/// stage's size, once per size, and nothing while held.
@Observable
final class StagePane {
  /// The size in pixels of the display whose picture shows, which gives the picture its shape: known once the Mac says
  /// which display it shows, kept while a dropped or paused link is tried again, and nil once the visit ends.
  private(set) var shape: CGSize?
  /// Fit, or 100%.
  private(set) var scale = ViewerScale.fit
  /// The layer the picture is drawn into.
  @ObservationIgnored let metalLayer = CAMetalLayer()
  /// Tells the visit a viewport, which its session sends the Mac.
  @ObservationIgnored var told: (Viewport) -> Void = { _ in }
  @ObservationIgnored private var viewport = StageViewport()

  /// Creates the pane, its layer set as the Mac's is.
  init() {
    PictureLayer.setUp(metalLayer)
  }

  /// A visit begins, or carries on after a pause: it tells its size afresh once the Mac says which display it shows.
  func begin() {
    viewport.newVisit()
  }

  /// The visit ended: the picture has its whole room again, at Fit, and nothing is told until a display of the next.
  func end() {
    shape = nil
    scale = .fit
    viewport.newVisit()
  }

  /// A new session began, which knows no size yet.
  func newSession() {
    viewport.newSession()
  }

  /// The Mac shows `display`, which gives the picture its shape.
  ///
  /// - Parameter display: The display.
  func show(display: DisplayInfo) {
    let pixels = CGSize(width: Int(display.pixelWidth), height: Int(display.pixelHeight))
    if pixels != shape {
      shape = pixels
    }
    tell(viewport.shows(display.id))
  }

  /// Fit, or 100%.
  ///
  /// - Parameter scale: Which.
  func show(scale: ViewerScale) {
    if scale != self.scale {
      self.scale = scale
    }
  }

  /// The picture is asked for again, at the same size.
  func askForPicture() {
    tell(viewport.ask())
  }

  /// The stage changed size.
  ///
  /// - Parameter pixels: The size in pixels the picture is drawn at.
  func resize(_ pixels: CGSize) {
    tell(viewport.resized(pixels))
  }

  /// Holds what is told, for `reason`, until it is let go: while the window is resized by hand, or the scene is away.
  ///
  /// - Parameter reason: Why it waits.
  func hold(_ reason: ViewportHold) {
    viewport.hold(reason)
  }

  /// Lets go of `reason`: once nothing holds it, the size it ended at is told, if it changed.
  ///
  /// - Parameter reason: Why it waited.
  func release(_ reason: ViewportHold) {
    tell(viewport.release(reason))
  }

  // Tells the visit a viewport, when there is one to tell, with a line in the log for each: every size told may start
  // the Mac's picture afresh, so a run on a device counts them.
  private func tell(_ viewport: Viewport?) {
    guard let viewport else {
      return
    }
    Log.stage.notice("Told the Mac a viewport: \(viewport.width) × \(viewport.height) on display \(viewport.display)")
    told(viewport)
  }
}
