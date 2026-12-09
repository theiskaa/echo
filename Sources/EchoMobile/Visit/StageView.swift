#if os(iOS)
  import EchoUI
  import UIKit

  /// The stage the picture shows on: it holds the visit's layer, as large as itself in the screen's own pixels with
  /// the picture's corner rounded, and tells the visit its size as it changes. It has no ground of its own: the
  /// picture is a card on the page's.
  final class StageView: UIView {
    private let visit: MobileVisit

    /// Creates the stage.
    ///
    /// - Parameter visit: The visit whose layer it shows.
    init(visit: MobileVisit) {
      self.visit = visit
      super.init(frame: .zero)
      visit.layer.cornerRadius = MainLayout.screenRadius
      visit.layer.cornerCurve = .continuous
      visit.layer.masksToBounds = true
      layer.addSublayer(visit.layer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    override func layoutSubviews() {
      super.layoutSubviews()
      let scale = window?.windowScene?.screen.nativeScale ?? traitCollection.displayScale
      let pixels = StagePixels.of(bounds.size, nativeScale: scale)
      // The layer follows the stage at once, without the implicit animation a sublayer's changes get.
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      visit.layer.frame = bounds
      visit.layer.contentsScale = scale
      visit.layer.drawableSize = pixels
      CATransaction.commit()
      visit.resize(pixels)
    }
  }
#endif
