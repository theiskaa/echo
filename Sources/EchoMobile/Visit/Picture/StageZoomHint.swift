#if os(iOS)
  import EchoFront
  import EchoUI
  import UIKit

  /// The zoom hint as the stage draws it, without SwiftUI, so following a zoom or a pan each frame changes only its
  /// words, as they change, and a layer's frame: a small capsule with the zoom in words (``ZoomHint``). It comes in at
  /// once on a short fade and goes on a longer one. A tap on it while it shows goes back to Fit. It is hidden from
  /// VoiceOver, as the stage's value says the same and its actions go to Fit.
  final class StageZoomHint: UIView {
    /// The person tapped it.
    var tapped: () -> Void = {}
    private let figure = UILabel()
    // Whether it shows, or is on its way in.
    private(set) var shows = false
    // The words measured, the width they were measured in, and their size, measured again only as either changes or
    // the text size does.
    private var measured: (words: String, width: CGFloat, size: CGSize)?

    /// The zoom in words, as it says it.
    var words: String? {
      figure.text
    }

    /// Creates the hint, hidden.
    init() {
      super.init(frame: .zero)
      isUserInteractionEnabled = false
      accessibilityElementsHidden = true
      alpha = .zero
      layer.cornerCurve = .continuous
      figure.font = UIFontMetrics(forTextStyle: .footnote)
        .scaledFont(for: .monospacedDigitSystemFont(ofSize: ZoomHintLook.figureSize, weight: .medium))
      figure.adjustsFontForContentSizeCategory = true
      addSubview(figure)
      addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tap)))
      registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (hint: StageZoomHint, _) in
        hint.colour()
      }
      registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (hint: StageZoomHint, _) in
        hint.measured = nil
      }
      colour()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    /// Says the zoom, centred under `top` of `room`, and comes in if it isn't in.
    ///
    /// - Parameters:
    ///   - words: The zoom in words.
    ///   - room: What shows of the picture, on the stage.
    ///   - reduceMotion: Whether the person asked for less motion.
    func show(_ words: String, in room: CGRect, reduceMotion: Bool) {
      if figure.text != words {
        figure.text = words
      }
      let text = measure(words, in: room.width)
      let height = max(ZoomHintLook.height, text.height + ZoomHintLook.gap)
      let width = ZoomHintLook.padding * 2 + text.width
      CALayer.atOnce {
        frame = CGRect(
          x: room.midX - width / 2,
          y: room.minY + ZoomHintLook.top,
          width: width,
          height: height
        )
        layer.cornerRadius = height / 2
        figure.frame = CGRect(
          x: ZoomHintLook.padding,
          y: (height - text.height) / 2,
          width: text.width,
          height: text.height
        )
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

    // The size of the words in `width`, measured only where they or the width changed.
    private func measure(_ words: String, in width: CGFloat) -> CGSize {
      if let measured, measured.words == words, measured.width == width {
        return measured.size
      }
      let size = figure.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
      measured = (words, width, size)
      return size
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

    @objc private func tap() {
      tapped()
    }

    // Its colours in the appearance shown.
    private func colour() {
      backgroundColor = UIColor(ZoomHintLook.ground)
      figure.textColor = UIColor(ZoomHintLook.ink)
    }
  }
#endif
