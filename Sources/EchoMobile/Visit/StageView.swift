#if os(iOS)
  import EchoUI
  import UIKit

  /// The stage the picture shows on. It hosts the layer the picture is drawn into, which belongs to whatever keeps the
  /// visit, as a visit reuses one renderer through its reconnects. At Fit the picture is as large as the stage, in the
  /// screen's own pixels, with its corner rounded; at 100% it is one of the Mac's pixels to each pixel of this screen,
  /// scrolling in the stage, whose corner is rounded instead, from its top left, where the Mac's menu bar is, and
  /// centred while smaller than the stage. Either way it tells the size it draws at as it changes. As the scene goes
  /// to the background it hides the picture before the system takes the app's snapshot, so the snapshot never holds
  /// the Mac's screen. To VoiceOver it is one element: the Mac's screen, valued by where the visit stands.
  final class StageView: UIView {
    /// Fit, or 100%.
    var scale = ViewerScale.fit {
      didSet {
        if scale != oldValue {
          opensAtTopLeft = scale == .actual
          setNeedsLayout()
        }
      }
    }
    /// The shown display's size in pixels, once known.
    var display: CGSize? {
      didSet {
        if display != oldValue {
          opensAtTopLeft = scale == .actual
          setNeedsLayout()
        }
      }
    }

    private let picture: CAMetalLayer
    private let resized: (CGSize) -> Void
    private let scroller = UIScrollView()
    private let canvas = UIView()
    // Whether the next layout scrolls to the picture's top left, as it does once 100% or a new display begins.
    private var opensAtTopLeft = false

    /// Creates the stage.
    ///
    /// - Parameters:
    ///   - picture: The layer the picture is drawn into.
    ///   - resized: Receives the size in pixels the picture is drawn at, as it changes.
    init(picture: CAMetalLayer, resized: @escaping (CGSize) -> Void) {
      self.picture = picture
      self.resized = resized
      super.init(frame: .zero)
      scroller.contentInsetAdjustmentBehavior = .never
      scroller.panGestureRecognizer.allowedScrollTypesMask = .all
      scroller.clipsToBounds = true
      scroller.layer.cornerCurve = .continuous
      picture.cornerCurve = .continuous
      canvas.layer.addSublayer(picture)
      scroller.addSubview(canvas)
      addSubview(scroller)
      isAccessibilityElement = true
      let center = NotificationCenter.default
      center.addObserver(
        self,
        selector: #selector(sceneLeft),
        name: UIScene.didEnterBackgroundNotification,
        object: nil
      )
      center.addObserver(
        self,
        selector: #selector(sceneReturns),
        name: UIScene.willEnterForegroundNotification,
        object: nil
      )
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    override func layoutSubviews() {
      super.layoutSubviews()
      scroller.frame = bounds
      let nativeScale = window?.windowScene?.screen.nativeScale ?? traitCollection.displayScale
      let actual = scale == .actual ? display.flatMap { $0.width > 0 && $0.height > 0 ? $0 : nil } : nil
      let pixels = actual ?? StagePixels.of(bounds.size, nativeScale: nativeScale)
      let size = actual.map { CGSize(width: $0.width / nativeScale, height: $0.height / nativeScale) } ?? bounds.size
      let fits = actual == nil
      // The layer follows the stage at once, without the implicit animation a sublayer's changes get.
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      canvas.frame = CGRect(origin: .zero, size: size)
      picture.frame = canvas.bounds
      picture.contentsScale = nativeScale
      picture.drawableSize = pixels
      picture.cornerRadius = fits ? MainLayout.screenRadius : .zero
      picture.masksToBounds = fits
      scroller.layer.cornerRadius = fits ? .zero : MainLayout.screenRadius
      CATransaction.commit()
      scroller.contentSize = size
      scroller.isScrollEnabled = !fits
      let across = max(.zero, (bounds.width - size.width) / 2)
      let down = max(.zero, (bounds.height - size.height) / 2)
      scroller.contentInset = UIEdgeInsets(top: down, left: across, bottom: down, right: across)
      if opensAtTopLeft, actual != nil {
        opensAtTopLeft = false
        scroller.contentOffset = CGPoint(x: -across, y: -down)
      }
      resized(pixels)
    }

    // Before the handler returns, so the snapshot the system takes after it shows the card's ground, under the bar
    // that names the Mac.
    @objc private func sceneLeft(_ notification: Notification) {
      guard notification.object as? UIWindowScene === window?.windowScene else {
        return
      }
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      picture.isHidden = true
      CATransaction.commit()
      CATransaction.flush()
    }

    @objc private func sceneReturns(_ notification: Notification) {
      guard notification.object as? UIWindowScene === window?.windowScene else {
        return
      }
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      picture.isHidden = false
      CATransaction.commit()
    }
  }
#endif
