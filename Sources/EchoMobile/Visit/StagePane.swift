import CoreGraphics
import EchoFront
import EchoUI
import EchoViewer
import EchoWire
import Observation
import QuartzCore

/// Where every visit's picture shows on this device, as the Mac's picture pane is there, and what the stage's view
/// (``StageView``) reads: the layer the picture is drawn into, which outlives each visit, as a visit draws into it
/// through one renderer for all its reconnects; the picture's shape and Fit or 100%, as the visit last said; the
/// visit's chrome, which says what VoiceOver reads of the picture, and its input. It tells the Mac the stage's size
/// once per size, and nothing while held.
@Observable
final class StagePane {
  /// The size in pixels of the display whose picture shows, which gives the picture its shape: known once the Mac says
  /// which display it shows, kept while a dropped or paused link is tried again, and nil once the visit ends.
  private(set) var shape: CGSize?
  /// Fit, or 100%.
  private(set) var scale = ViewerScale.fit
  /// The visit as its window draws it, while one is under way.
  private(set) var chrome: ViewerChromeState?
  /// The layer the picture is drawn into.
  @ObservationIgnored let metalLayer = CAMetalLayer()
  /// The visit's input, while one is under way: nothing reaches it yet, as this device only watches.
  @ObservationIgnored private(set) var input: ViewerInput?
  /// Tells the visit a viewport, which its session sends the Mac.
  @ObservationIgnored var told: (Viewport) -> Void = { _ in }
  @ObservationIgnored private var viewport = StageViewport()
  // Whether a new shape waits for the stage to lay out at it, so the size it ends at is the one told.
  @ObservationIgnored private var reshaping = false

  /// Creates the pane, its layer set as the Mac's is.
  init() {
    PictureLayer.setUp(metalLayer)
  }

  /// A visit begins, or carries on after a pause: it tells its size afresh once the Mac says which display it shows.
  ///
  /// - Parameter input: The visit's input.
  func begin(_ input: ViewerInput) {
    self.input = input
    viewport.newVisit()
  }

  /// The visit ended: the picture has its whole room again, at Fit, and nothing is told until a display of the next.
  func end() {
    shape = nil
    scale = .fit
    chrome = nil
    input = nil
    _ = endReshaping()
    viewport.newVisit()
  }

  /// A new session began, which knows no size yet.
  func newSession() {
    viewport.newSession()
  }

  /// The Mac shows `display`, which gives the picture its shape. A shape new to the stage is laid out first, and the
  /// size the stage ends at is told then: the stage's last size would ask the Mac for a picture it doesn't fit.
  ///
  /// - Parameter display: The display.
  func show(display: DisplayInfo) {
    let pixels = CGSize(width: Int(display.pixelWidth), height: Int(display.pixelHeight))
    if pixels != shape {
      shape = pixels
      if !reshaping {
        reshaping = true
        viewport.hold(.fitting)
      }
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

  /// The visit as its window draws it now.
  ///
  /// - Parameter chrome: Its chrome.
  func draw(_ chrome: ViewerChromeState) {
    if chrome != self.chrome {
      self.chrome = chrome
    }
  }

  /// The picture is asked for again, at the same size.
  func askForPicture() {
    tell(viewport.ask())
  }

  /// The stage laid out, at the size it draws the picture at: a new shape waiting for it is told now.
  ///
  /// - Parameter pixels: The size in pixels the picture is drawn at.
  func resize(_ pixels: CGSize) {
    let resized = viewport.resized(pixels)
    tell(reshaping ? endReshaping() : resized)
  }

  /// Whether the person is resizing the window by hand: nothing is told meanwhile, and the size it ends at once done.
  ///
  /// - Parameter resizing: Whether they are.
  func resizing(_ resizing: Bool) {
    if resizing {
      viewport.hold(.resizing)
    } else {
      tell(viewport.release(.resizing))
    }
  }

  /// Hides the picture, or shows it again. Hidden as the scene stops being active, before the handler that said so
  /// returns, so neither the app switcher, which shows an inactive app as it is, nor the snapshot the system takes in
  /// the background ever holds the Mac's screen: they show the card's ground under the bar.
  ///
  /// - Parameter hidden: Whether the picture hides.
  func hide(_ hidden: Bool) {
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    metalLayer.isHidden = hidden
    CATransaction.commit()
    if hidden {
      CATransaction.flush()
    }
  }

  /// The scene went to the background, or came back from it. Away, nothing is told as the system lays the scene out
  /// at other sizes for it; back, the size the stage ends at is told, if it changed.
  ///
  /// - Parameter away: Whether the scene is away.
  func away(_ away: Bool) {
    if away {
      viewport.hold(.background)
    } else {
      tell(viewport.release(.background))
    }
  }

  // The stage is laid out at the new shape, or the visit it was for ended.
  private func endReshaping() -> Viewport? {
    guard reshaping else {
      return nil
    }
    reshaping = false
    return viewport.release(.fitting)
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
