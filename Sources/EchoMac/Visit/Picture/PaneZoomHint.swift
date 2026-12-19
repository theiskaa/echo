import AppKit
import EchoUI

/// The zoom hint over the picture: a small capsule at the top middle with the zoom in words (``ZoomHint``), shown
/// while the person zooms and gone a moment after, as iOS draws it. It comes in on a short fade and goes on a longer
/// one, and takes no clicks: the picture under it gets them.
final class PaneZoomHint: NSView {
  private let figure = NSTextField(labelWithString: "")
  // Whether it shows, or is on its way in.
  private(set) var shows = false
  // The room it was last placed in.
  private var placedIn: CGRect?

  /// The zoom in words, as it says it.
  var words: String {
    figure.stringValue
  }

  /// Creates the hint, hidden.
  init() {
    super.init(frame: .zero)
    wantsLayer = true
    alphaValue = .zero
    layer?.cornerCurve = .continuous
    figure.font = .monospacedDigitSystemFont(ofSize: ZoomHintLook.figureSize, weight: .medium)
    figure.alignment = .center
    addSubview(figure)
    setAccessibilityElement(false)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    nil
  }

  // Clicks go through it to the picture.
  override func hitTest(_ point: NSPoint) -> NSView? {
    nil
  }

  /// Says the zoom, centred at the top of `room`, and comes in if it isn't in.
  ///
  /// - Parameters:
  ///   - words: The zoom in words.
  ///   - room: What shows of the picture, in the superview, counted from its foot.
  ///   - reduceMotion: Whether the person asked for less motion.
  func show(_ words: String, in room: CGRect, reduceMotion: Bool) {
    // Each step of a zoom says it again: the same words in the same room are measured and placed once.
    guard !shows || figure.stringValue != words || placedIn != room else {
      return
    }
    placedIn = room
    if figure.stringValue != words {
      figure.stringValue = words
    }
    let text = figure.intrinsicContentSize
    let height = max(ZoomHintLook.height, text.height + ZoomHintLook.gap)
    let width = ZoomHintLook.padding * 2 + text.width
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    frame = CGRect(
      x: round(room.midX - width / 2),
      y: room.maxY - ZoomHintLook.top - height,
      width: width,
      height: height
    )
    layer?.cornerRadius = height / 2
    figure.frame = CGRect(
      x: ZoomHintLook.padding,
      y: (height - text.height) / 2,
      width: text.width,
      height: text.height
    )
    CATransaction.commit()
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

  override var wantsUpdateLayer: Bool {
    true
  }

  override func updateLayer() {
    super.updateLayer()
    effectiveAppearance.performAsCurrentDrawingAppearance {
      layer?.backgroundColor = NSColor(ZoomHintLook.ground).cgColor
    }
    figure.textColor = NSColor(ZoomHintLook.ink)
  }
}
