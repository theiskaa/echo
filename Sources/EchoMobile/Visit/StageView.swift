#if os(iOS)
  import EchoUI
  import UIKit

  /// The stage the picture shows on, laid out as ``StageLayout`` says from its pane (``StagePane``): it hosts the
  /// pane's layer, which outlives it, and tells the pane the size it draws the picture at as it lays out. At 100% it
  /// scrolls from the picture's top left, where the Mac's menu bar is. It lays out again as the pane's shape or scale
  /// changes and as it moves to another screen, whose scale may differ. To VoiceOver it is one element: the Mac's
  /// screen, valued by where the visit stands.
  final class StageView: UIView {
    private weak var pane: StagePane?
    private let scroller = UIScrollView()
    private let canvas = UIView()
    // What it last laid out for, so a change lays it out again.
    private var shown: (scale: ViewerScale, shape: CGSize?)?
    // Whether the next layout scrolls to the picture's top left, as it does once 100% or a new display begins.
    private var opensAtTopLeft = false

    /// Creates the stage over its pane.
    ///
    /// - Parameter pane: Where the visit's picture shows; the stage is empty once it is gone.
    init(pane: StagePane?) {
      self.pane = pane
      super.init(frame: .zero)
      scroller.contentInsetAdjustmentBehavior = .never
      scroller.panGestureRecognizer.allowedScrollTypesMask = .all
      scroller.clipsToBounds = true
      scroller.layer.cornerCurve = .continuous
      if let picture = pane?.metalLayer {
        picture.cornerCurve = .continuous
        canvas.layer.addSublayer(picture)
      }
      scroller.addSubview(canvas)
      addSubview(scroller)
      isAccessibilityElement = true
      registerForTraitChanges([UITraitDisplayScale.self]) { (view: StageView, _) in
        view.setNeedsLayout()
      }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    /// Reads the pane again: a new scale or shape lays the stage out afresh, and VoiceOver reads the visit as it
    /// stands.
    func update() {
      guard let pane else {
        return
      }
      if shown?.scale != pane.scale || shown?.shape != pane.shape {
        shown = (pane.scale, pane.shape)
        opensAtTopLeft = pane.scale == .actual
        setNeedsLayout()
      }
      accessibilityLabel = pane.chrome?.screenLabel
      accessibilityValue = pane.chrome?.status
    }

    override func didMoveToWindow() {
      super.didMoveToWindow()
      setNeedsLayout()
    }

    override func layoutSubviews() {
      super.layoutSubviews()
      guard let pane else {
        return
      }
      scroller.frame = bounds
      let nativeScale = window?.windowScene?.screen.nativeScale ?? traitCollection.displayScale
      let layout = StageLayout(room: bounds.size, scale: pane.scale, display: pane.shape, nativeScale: nativeScale)
      let picture = pane.metalLayer
      // The layer follows the stage at once, without the implicit animation a sublayer's changes get.
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      canvas.frame = CGRect(origin: .zero, size: layout.size)
      picture.frame = canvas.bounds
      picture.contentsScale = nativeScale
      picture.drawableSize = layout.pixels
      picture.cornerRadius = layout.roundsPicture ? MainLayout.screenRadius : .zero
      picture.masksToBounds = layout.roundsPicture
      scroller.layer.cornerRadius = layout.roundsPicture ? .zero : MainLayout.screenRadius
      CATransaction.commit()
      scroller.contentSize = layout.size
      scroller.isScrollEnabled = !layout.roundsPicture
      let margin = layout.margin
      scroller.contentInset = UIEdgeInsets(
        top: margin.height,
        left: margin.width,
        bottom: margin.height,
        right: margin.width
      )
      if opensAtTopLeft, !layout.roundsPicture {
        opensAtTopLeft = false
        scroller.contentOffset = CGPoint(x: -margin.width, y: -margin.height)
      }
      pane.resize(layout.pixels)
    }
  }
#endif
