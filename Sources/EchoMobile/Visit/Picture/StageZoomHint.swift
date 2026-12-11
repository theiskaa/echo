#if os(iOS)
  import EchoUI
  import UIKit

  /// The zoom hint as the stage draws it, without SwiftUI, so following a zoom or a pan each frame changes only its
  /// words, as they change, and a layer's frame: a small capsule with the zoom in figures and, past Fit, a tiny
  /// outline of the Mac's display with the part that shows filled in (``ZoomHint``). It comes in at once on a short
  /// fade and goes on a longer one, takes no touches, and is hidden from VoiceOver, as the stage's value says the same.
  final class StageZoomHint: UIView {
    private let figure = UILabel()
    private let outline = UIView()
    private let part = CALayer()
    // Whether it shows, or is on its way in.
    private(set) var shows = false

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
      outline.layer.borderWidth = ZoomHintLook.lineWidth
      outline.layer.cornerRadius = ZoomHintLook.outlineCorner
      outline.clipsToBounds = true
      outline.layer.addSublayer(part)
      addSubview(figure)
      addSubview(outline)
      registerForTraitChanges([UITraitUserInterfaceStyle.self, UITraitAccessibilityContrast.self]) {
        (hint: StageZoomHint, _) in
        hint.colour()
      }
      colour()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    /// Says the zoom and, past Fit, the part that shows, centred under `top` of `room`, and comes in if it isn't in.
    ///
    /// - Parameters:
    ///   - words: The zoom in figures.
    ///   - shown: What of the display shows, as shares of it, past Fit; nil at Fit.
    ///   - display: The display's size, which the outline takes the shape of.
    ///   - room: What shows of the picture, on the stage.
    ///   - reduceMotion: Whether the person asked for less motion.
    func show(_ words: String, shown: CGRect?, display: CGSize, in room: CGRect, reduceMotion: Bool) {
      if figure.text != words {
        figure.text = words
      }
      let largeText = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
      let outlined = ZoomHint.showsOutline(zoomed: shown != nil, largeText: largeText)
      let outlineSize = outlined ? ZoomHint.outline(display) : .zero
      let text = figure.sizeThatFits(CGSize(width: room.width, height: .greatestFiniteMagnitude))
      let height = max(ZoomHintLook.height, text.height + ZoomHintLook.gap)
      let width =
        ZoomHintLook.padding * 2 + text.width + (outlined ? ZoomHintLook.gap + outlineSize.width : .zero)
      CATransaction.begin()
      CATransaction.setDisableActions(true)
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
      outline.isHidden = !outlined
      if outlined, let shown {
        outline.frame = CGRect(
          x: figure.frame.maxX + ZoomHintLook.gap,
          y: (height - outlineSize.height) / 2,
          width: outlineSize.width,
          height: outlineSize.height
        )
        part.frame = ZoomHint.part(shown, in: outlineSize)
      }
      CATransaction.commit()
      guard !shows else {
        return
      }
      shows = true
      UIView.animate(withDuration: reduceMotion ? Motion.reducedDuration : Motion.cardIn) {
        self.alpha = 1
      }
    }

    /// Goes, on a fade.
    func hide() {
      guard shows else {
        return
      }
      shows = false
      UIView.animate(withDuration: Motion.zoomHintOut, delay: .zero, options: .curveEaseOut) {
        self.alpha = .zero
      }
    }

    // Its colours in the appearance and contrast shown.
    private func colour() {
      let strong = traitCollection.accessibilityContrast == .high
      let ink = UIColor(ZoomHintLook.ink)
      backgroundColor = UIColor(ZoomHintLook.ground)
      figure.textColor = ink
      outline.layer.borderColor =
        ink.withAlphaComponent(strong ? ZoomHintLook.lineStrong : ZoomHintLook.line)
        .resolvedColor(with: traitCollection)
        .cgColor
      part.backgroundColor =
        ink.withAlphaComponent(strong ? ZoomHintLook.partStrong : ZoomHintLook.part)
        .resolvedColor(with: traitCollection)
        .cgColor
    }
  }
#endif
