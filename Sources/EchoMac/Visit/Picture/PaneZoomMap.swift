import AppKit
import EchoFront
import EchoUI

/// The map of the other Mac's display in the top trailing corner of the picture while it is zoomed past Fit, drawn
/// with layers so following a zoom or a scroll changes only two frames: the display's outline in its shape with the
/// part that shows outlined in it (``ZoomMap``), on the overlay chips' ground, as iOS draws it. It comes and goes on a
/// short fade. A click on it goes back to Fit, and a drag in it moves the view to have the point under the pointer in
/// its middle.
final class PaneZoomMap: NSView {
  /// The person clicked it.
  var clicked: () -> Void = {}
  /// The person dragged in it, to this place of the display, as shares of it across and down.
  var dragged: (CGPoint) -> Void = { _ in }
  /// The drag in it ended.
  var lifted: () -> Void = {}
  private let part = CALayer()
  // Whether it shows, or is on its way in.
  private(set) var shows = false
  // The part of the display it shows, as last drawn.
  private var shown: CGRect?
  // Where the press on it began, in the window, while it is still a click.
  private var pressedAt: CGPoint?
  /// Creates the map, hidden.
  init() {
    super.init(frame: .zero)
    wantsLayer = true
    alphaValue = .zero
    layer?.cornerCurve = .continuous
    layer?.cornerRadius = ZoomHintLook.mapCorner
    layer?.borderWidth = ZoomHintLook.lineWidth
    layer?.masksToBounds = true
    part.cornerCurve = .continuous
    part.cornerRadius = ZoomHintLook.partCorner
    part.borderWidth = ZoomHintLook.lineWidth
    layer?.addSublayer(part)
    setAccessibilityElement(false)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    nil
  }

  /// Shows the part that shows of the display in a frame of the map's own size, and comes in if it isn't in.
  ///
  /// - Parameters:
  ///   - shown: What of the display shows, as shares of it.
  ///   - frame: Where the map stands, in its superview.
  ///   - reduceMotion: Whether the person asked for less motion.
  func show(_ shown: CGRect, frame: CGRect, reduceMotion: Bool) {
    // Each step of a zoom shows it again: the same part in the same place is drawn once.
    guard !shows || self.shown != shown || self.frame != frame else {
      return
    }
    self.shown = shown
    CALayer.atOnce {
      self.frame = frame
      // The map's rules count from its top left, its layer from its foot.
      let drawn = ZoomMap.part(shown, in: frame.size)
      part.frame = CGRect(x: drawn.minX, y: frame.height - drawn.maxY, width: drawn.width, height: drawn.height)
    }
    guard !shows else {
      return
    }
    shows = true
    NSAnimationContext.runAnimationGroup { context in
      context.duration = reduceMotion ? Motion.reducedDuration : Motion.cardIn
      animator().alphaValue = 1
    }
  }

  /// Goes, on a fade.
  func hide() {
    guard shows else {
      return
    }
    shows = false
    NSAnimationContext.runAnimationGroup { context in
      context.duration = Motion.zoomHintOut
      context.timingFunction = CAMediaTimingFunction(name: .easeOut)
      animator().alphaValue = .zero
    }
  }

  // Gone, it takes no clicks: the picture under it gets them.
  override func hitTest(_ point: NSPoint) -> NSView? {
    shows ? super.hitTest(point) : nil
  }

  override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
    true
  }

  override func mouseDown(with event: NSEvent) {
    pressedAt = event.locationInWindow
  }

  override func mouseDragged(with event: NSEvent) {
    let at = event.locationInWindow
    if let pressedAt, hypot(at.x - pressedAt.x, at.y - pressedAt.y) < AppDragSource.threshold {
      return
    }
    pressedAt = nil
    let point = convert(at, from: nil)
    dragged(ZoomMap.place(CGPoint(x: point.x, y: bounds.height - point.y), in: bounds.size))
  }

  override func mouseUp(with event: NSEvent) {
    if pressedAt == nil {
      lifted()
    } else {
      clicked()
    }
    pressedAt = nil
  }

  override func updateLayer() {
    super.updateLayer()
    colour()
  }

  override var wantsUpdateLayer: Bool {
    true
  }

  override func viewDidChangeEffectiveAppearance() {
    super.viewDidChangeEffectiveAppearance()
    needsDisplay = true
  }

  // The appearances of more contrast, and the plain ones they are told from.
  private static let strongAppearances: [NSAppearance.Name] = [
    .accessibilityHighContrastAqua,
    .accessibilityHighContrastDarkAqua,
  ]
  private static let appearances: [NSAppearance.Name] = [.aqua, .darkAqua] + strongAppearances

  // Its colours in the appearance and contrast shown.
  private func colour() {
    // More contrast, as the person asked, shows in the appearance the map is drawn in.
    let strong =
      effectiveAppearance.bestMatch(from: Self.appearances)
      .map(Self.strongAppearances.contains) == true
    let ink = NSColor(ZoomHintLook.ink)
    effectiveAppearance.performAsCurrentDrawingAppearance {
      layer?.backgroundColor = NSColor(ZoomHintLook.ground).cgColor
      layer?.borderColor =
        ink.withAlphaComponent(strong ? ZoomHintLook.lineStrong : ZoomHintLook.line)
        .cgColor
      part.borderColor = ink.cgColor
      part.backgroundColor =
        ink.withAlphaComponent(strong ? ZoomHintLook.partStrong : ZoomHintLook.part)
        .cgColor
    }
  }
}
