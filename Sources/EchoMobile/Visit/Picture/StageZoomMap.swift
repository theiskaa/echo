#if os(iOS)
  import EchoFront
  import EchoUI
  import UIKit

  /// The map of the Mac's display as the stage draws it while the person moves a picture zoomed past Fit, without
  /// SwiftUI, so following a zoom or a pan each frame changes only two frames: the display's outline in its shape with
  /// the part that shows outlined in it (``ZoomMap``), on the overlay chips' ground, in the top trailing corner of what
  /// shows of the picture. It comes and goes on a short fade. A tap on it goes back to Fit, and a drag in it moves the
  /// view to the point under the finger, which the Mac is asked for as it lifts. While Trackpad mode's pointer pushes
  /// the view along, the edge it pushes toward is lined in the accent. It is hidden from VoiceOver, as the stage's
  /// value says what shows and its actions go to Fit.
  final class StageZoomMap: UIView {
    /// The person tapped it.
    var tapped: () -> Void = {}
    /// The person dragged in it, to this place of the display, as shares of it across and down.
    var dragged: (CGPoint) -> Void = { _ in }
    /// The finger dragging in it lifted, or the drag was cut short.
    var lifted: () -> Void = {}
    /// Whether a finger drags in it.
    private(set) var dragging = false
    private let part = CALayer()
    private let push = CAShapeLayer()
    // Which way the pointer pushes the view, by sign; none while it doesn't.
    private var pushing = CGPoint.zero
    // Whether it shows, or is on its way in.
    private(set) var shows = false
    // The way and the size the pushed edge's line was drawn for, drawn again only as either changes.
    private var lined: (way: CGPoint, size: CGSize)?

    /// Creates the map, hidden.
    init() {
      super.init(frame: .zero)
      isUserInteractionEnabled = false
      alpha = .zero
      layer.cornerCurve = .continuous
      layer.cornerRadius = ZoomHintLook.mapCorner
      layer.borderWidth = ZoomHintLook.lineWidth
      part.cornerCurve = .continuous
      part.cornerRadius = ZoomHintLook.partCorner
      part.borderWidth = ZoomHintLook.lineWidth
      layer.addSublayer(part)
      push.lineWidth = ZoomHintLook.pushWidth
      push.fillColor = nil
      layer.addSublayer(push)
      clipsToBounds = true
      accessibilityElementsHidden = true
      addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tap)))
      addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(drag)))
      registerForTraitChanges([UITraitUserInterfaceStyle.self, UITraitAccessibilityContrast.self]) {
        (map: StageZoomMap, _) in
        map.colour()
      }
      colour()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    /// Shows the part that shows of the display, with the map's top trailing corner at `corner`, and comes in if it
    /// isn't in.
    ///
    /// - Parameters:
    ///   - shown: What of the display shows, as shares of it.
    ///   - display: The display's size, which the map takes the shape of.
    ///   - corner: Where its top trailing corner stands, on the stage.
    ///   - reduceMotion: Whether the person asked for less motion.
    func show(_ shown: CGRect, display: CGSize, corner: CGPoint, reduceMotion: Bool) {
      let size = ZoomMap.size(display, look: .tokens)
      CALayer.atOnce {
        frame = CGRect(x: corner.x - size.width, y: corner.y, width: size.width, height: size.height)
        part.frame = ZoomMap.part(shown, in: size)
        linePush()
      }
      guard !shows else {
        return
      }
      shows = true
      isUserInteractionEnabled = true
      UIView.animate(
        withDuration: reduceMotion ? Motion.reducedDuration : Motion.cardIn,
        delay: .zero,
        options: [.allowUserInteraction, .beginFromCurrentState]
      ) {
        self.alpha = 1
      }
    }

    /// Goes, on a fade, through which a tap on it still lands on it.
    func hide() {
      guard shows else {
        return
      }
      shows = false
      UIView.animate(
        withDuration: Motion.zoomHintOut,
        delay: .zero,
        options: [.curveEaseOut, .allowUserInteraction, .beginFromCurrentState]
      ) {
        self.alpha = .zero
      } completion: { _ in
        self.isUserInteractionEnabled = self.shows
      }
    }

    /// Whether a finger at `point` of the stage lands on it: in its reach (``OverlayReach``) while it shows or fades.
    ///
    /// - Parameter point: The point, on the stage.
    /// - Returns: Whether it does.
    func reaches(_ point: CGPoint) -> Bool {
      let drawn = layer.presentation() ?? layer
      let reach = OverlayReach.frame(frame, in: superview?.bounds)
      return (shows || drawn.opacity > .zero) && reach.contains(point)
    }

    // Its own, as a view fading out is clear to UIKit's from the start of its fade, though it still shows.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
      isUserInteractionEnabled && self.point(inside: point, with: event) ? self : nil
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
      let room = superview.map { convert($0.bounds, from: $0) }
      let reach = OverlayReach.frame(bounds, in: room)
      return reach.contains(point)
    }

    /// Lines the edge the pointer pushes the view toward, or none.
    ///
    /// - Parameter way: Which way, by sign across and down; none while it doesn't push.
    func pushes(_ way: CGPoint) {
      guard way != pushing else {
        return
      }
      pushing = way
      CALayer.atOnce {
        linePush()
      }
    }

    override func tintColorDidChange() {
      super.tintColorDidChange()
      colour()
    }

    // The line along the edge pushed toward, for the map's size now.
    private func linePush() {
      guard lined?.way != pushing || lined?.size != bounds.size else {
        return
      }
      lined = (pushing, bounds.size)
      let path = UIBezierPath()
      for line in ZoomMap.edges(pushing, in: bounds.size) {
        path.move(to: line.from)
        path.addLine(to: line.to)
      }
      push.frame = bounds
      push.path = path.cgPath
    }

    @objc private func tap() {
      tapped()
    }

    /// A finger drags in it: the view follows, and the drag's end is told.
    ///
    /// - Parameter pan: The drag.
    @objc func drag(_ pan: UIPanGestureRecognizer) {
      switch pan.state {
      case .began, .changed:
        dragging = true
        dragged(ZoomMap.place(pan.location(in: self), in: bounds.size))
      case .ended:
        dragged(ZoomMap.place(pan.location(in: self), in: bounds.size))
        dragging = false
        lifted()
      case .cancelled, .failed:
        dragging = false
        lifted()
      default:
        break
      }
    }

    // Its colours in the appearance and contrast shown.
    private func colour() {
      let strong = traitCollection.accessibilityContrast == .high
      let ink = UIColor(ZoomHintLook.ink)
      backgroundColor = UIColor(ZoomHintLook.ground)
      layer.borderColor =
        ink.withAlphaComponent(strong ? ZoomHintLook.lineStrong : ZoomHintLook.line)
        .resolvedColor(with: traitCollection)
        .cgColor
      part.borderColor =
        ink
        .resolvedColor(with: traitCollection)
        .cgColor
      part.backgroundColor =
        ink.withAlphaComponent(strong ? ZoomHintLook.partStrong : ZoomHintLook.part)
        .resolvedColor(with: traitCollection)
        .cgColor
      push.strokeColor =
        tintColor
        .resolvedColor(with: traitCollection)
        .cgColor
    }
  }
#endif
