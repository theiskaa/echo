import AppKit
import EchoFront
import SwiftUI

/// The open Mac's page's view of the visit's still (``LiveStill``): it hosts the still's layer in the still's frame
/// on the page and tells the still how many pixels that is, so none is made larger. It draws nothing of its own, so the
/// Mac's icon under it shows until there is a still. Not a SwiftUI image: the still is made and swapped on its layer
/// each beat, without redrawing the window's content.
struct PageStillTile: NSViewRepresentable {
  /// The still it shows.
  let still: LiveStill

  func makeNSView(context: Context) -> Tile {
    Tile(still: still)
  }

  func updateNSView(_ view: Tile, context: Context) {}

  /// The view that holds the still's layer, as large as itself.
  final class Tile: NSView {
    private let still: LiveStill

    /// Creates the view over the still's layer.
    ///
    /// - Parameter still: The still.
    init(still: LiveStill) {
      self.still = still
      super.init(frame: .zero)
      wantsLayer = true
      layer?.addSublayer(still.layer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
      nil
    }

    override func viewDidChangeBackingProperties() {
      super.viewDidChangeBackingProperties()
      needsLayout = true
    }

    override func layout() {
      super.layout()
      CALayer.atOnce {
        still.layer.frame = bounds
      }
      still.fit(convertToBacking(bounds).size)
    }
  }
}
