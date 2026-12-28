#if os(iOS)
  import EchoUI
  import UIKit

  /// The mark a Touch mode hold shows under the finger (``HoldMarkLook``): a ring in the accent that fills over the
  /// hold's wait while the finger rests, showing only once a tap would have lifted, then full with a word under it
  /// that says what lifting will do; once the finger moves it drags, and the word becomes the closed hand that follows
  /// it. The word comes on a spring from a little smaller, which takes over from wherever it stood; with less motion
  /// asked for, the ring shows only once full and the word comes at once. It goes on a short fade. It is hidden from
  /// VoiceOver and takes no touches.
  final class StageHoldMark: UIView {
    /// Whether the person asked for less motion.
    var reduceMotion = false
    private let track = CAShapeLayer()
    private let fill = CAShapeLayer()
    private let word = UILabel()
    private let hand = UIImageView()
    private let capsule = UIView()

    /// Creates the mark, hidden.
    init() {
      let side = HoldMarkLook.ring
      super.init(frame: CGRect(origin: .zero, size: CGSize(width: side, height: side)))
      isUserInteractionEnabled = false
      accessibilityElementsHidden = true
      isHidden = true
      let circle = UIBezierPath(ovalIn: bounds.insetBy(dx: HoldMarkLook.line / 2, dy: HoldMarkLook.line / 2))
      // The fill starts at the top and goes round clockwise, as a timer's does.
      fill.transform = CATransform3DMakeRotation(-.pi / 2, 0, 0, 1)
      for ring in [track, fill] {
        ring.frame = bounds
        ring.path = circle.cgPath
        ring.fillColor = nil
        ring.lineWidth = HoldMarkLook.line
        ring.lineCap = .round
        layer.addSublayer(ring)
      }
      track.opacity = HoldMarkLook.track
      capsule.backgroundColor = UIColor(HoldMarkLook.ground)
      capsule.layer.cornerCurve = .continuous
      word.font = UIFontMetrics(forTextStyle: .caption1)
        .scaledFont(for: .systemFont(ofSize: HoldMarkLook.wordSize, weight: .semibold))
      word.adjustsFontForContentSizeCategory = true
      word.textColor = UIColor(HoldMarkLook.ink)
      hand.image = UIImage(systemName: HoldMarkLook.grab)
      hand.tintColor = UIColor(HoldMarkLook.ink)
      capsule.addSubview(word)
      capsule.addSubview(hand)
      addSubview(capsule)
      colour()
      registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (mark: StageHoldMark, _) in
        mark.colour()
      }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    override func tintColorDidChange() {
      super.tintColorDidChange()
      colour()
    }

    /// A finger rests at `point`: the ring fills over `wait`, showing once a tap would have lifted.
    ///
    /// - Parameters:
    ///   - point: Where, on the stage.
    ///   - wait: The hold's wait.
    func filling(at point: CGPoint, over wait: Duration) {
      reset(at: point)
      guard !reduceMotion else {
        return
      }
      let seconds = wait / .seconds(1)
      isHidden = false
      let sweep = CABasicAnimation(keyPath: "strokeEnd")
      sweep.fromValue = 0
      sweep.toValue = 1
      sweep.duration = seconds
      let shows = CAKeyframeAnimation(keyPath: "opacity")
      shows.values = [0, 0, 1]
      let from = HoldMarkLook.showsFrom
      shows.keyTimes = [0, NSNumber(value: from), NSNumber(value: from + HoldMarkLook.showsOver)]
      shows.duration = seconds
      fill.strokeEnd = 1
      fill.add(sweep, forKey: "sweep")
      layer.add(shows, forKey: "shows")
    }

    /// The hold's wait ran: the ring is full, and the word under it says what lifting will do.
    ///
    /// - Parameter words: The word.
    func full(_ words: String) {
      fill.removeAnimation(forKey: "sweep")
      layer.removeAnimation(forKey: "shows")
      fill.strokeEnd = 1
      isHidden = false
      alpha = 1
      word.text = words
      word.isHidden = false
      hand.isHidden = true
      layOutCapsule(word.intrinsicContentSize)
      capsule.isHidden = false
      come(capsule)
    }

    /// The finger moved and drags: the word becomes the closed hand.
    func grabbed() {
      guard !isHidden else {
        return
      }
      word.isHidden = true
      hand.isHidden = false
      hand.preferredSymbolConfiguration = UIImage.SymbolConfiguration(font: word.font)
      layOutCapsule(hand.intrinsicContentSize)
      come(capsule)
    }

    /// The mark follows the finger.
    ///
    /// - Parameter point: Where it is, on the stage.
    func move(to point: CGPoint) {
      center = point
    }

    /// The mark goes on a short fade.
    func fade() {
      guard !isHidden else {
        return
      }
      UIView.animate(withDuration: Motion.crossFade, delay: .zero, options: [.beginFromCurrentState]) {
        self.alpha = .zero
      } completion: { done in
        if done {
          self.isHidden = true
        }
      }
    }

    /// The mark goes at once, as the touch was a tap, a slide or more fingers.
    func cancel() {
      fill.removeAllAnimations()
      layer.removeAllAnimations()
      capsule.layer.removeAllAnimations()
      isHidden = true
    }

    // The mark stands at `point`, its ring empty, its word gone.
    private func reset(at point: CGPoint) {
      cancel()
      alpha = 1
      center = point
      fill.strokeEnd = 0
      capsule.isHidden = true
    }

    // The capsule round what it holds, under the ring.
    private func layOutCapsule(_ content: CGSize) {
      let padding = HoldMarkLook.wordPadding
      let size = CGSize(width: content.width + padding.width * 2, height: content.height + padding.height * 2)
      capsule.bounds = CGRect(origin: .zero, size: size)
      capsule.center = CGPoint(x: bounds.midX, y: bounds.maxY + HoldMarkLook.wordGap + size.height / 2)
      capsule.layer.cornerRadius = size.height / 2
      for content in [word, hand] {
        content.frame = CGRect(origin: CGPoint(x: padding.width, y: padding.height), size: content.intrinsicContentSize)
      }
    }

    // The capsule comes on a spring from a little smaller, from wherever it stood; at once with less motion.
    private func come(_ view: UIView) {
      guard !reduceMotion else {
        view.transform = .identity
        return
      }
      view.transform = CGAffineTransform(scaleX: HoldMarkLook.wordFrom, y: HoldMarkLook.wordFrom)
      UIView.animate(
        springDuration: HoldMarkLook.wordIn,
        bounce: HoldMarkLook.wordBounce,
        options: [.beginFromCurrentState]
      ) {
        view.transform = .identity
      }
    }

    private func colour() {
      track.strokeColor = tintColor.cgColor
      fill.strokeColor = tintColor.cgColor
      capsule.backgroundColor = UIColor(HoldMarkLook.ground)
    }
  }
#endif
