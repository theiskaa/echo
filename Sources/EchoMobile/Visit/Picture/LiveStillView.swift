#if os(iOS)
  import SwiftUI

  /// The home's card's view of the open visit's still (``LiveStill``): it hosts the still's layer over the picture's
  /// place in the card and tells the still how many pixels that is, so none is made larger. It draws nothing of its
  /// own, so the Mac's icon under it shows until there is a still, and again once the still is let go. Not a SwiftUI
  /// image: the layer is emptied in the scene's own hide step, without waiting for a view's next update.
  struct LiveStillView: UIViewRepresentable {
    /// The still it shows.
    let still: LiveStill

    func makeUIView(context: Context) -> Tile {
      Tile(still: still)
    }

    func updateUIView(_ view: Tile, context: Context) {}

    /// The view that holds the still's layer, as large as itself.
    final class Tile: UIView {
      private let still: LiveStill

      /// Creates the view over the still's layer.
      ///
      /// - Parameter still: The still.
      init(still: LiveStill) {
        self.still = still
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        layer.addSublayer(still.layer)
        registerForTraitChanges([UITraitDisplayScale.self]) { (view: Tile, _) in
          view.setNeedsLayout()
        }
      }

      @available(*, unavailable)
      required init?(coder: NSCoder) {
        nil
      }

      override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        still.layer.frame = bounds
        CATransaction.commit()
        let scale = traitCollection.displayScale
        still.fit(CGSize(width: bounds.width * scale, height: bounds.height * scale))
      }
    }
  }
#endif
