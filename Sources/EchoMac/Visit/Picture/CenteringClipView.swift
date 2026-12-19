import AppKit

/// A clip view that keeps a picture smaller than it in the middle, in whole points as ``PictureFit`` places it, rather
/// than at the bottom left, and says each time it scrolls.
final class CenteringClipView: NSClipView {
  /// Told each time it scrolls, by hand or as asked.
  var moved: () -> Void = {}

  override func scroll(to newOrigin: NSPoint) {
    super.scroll(to: newOrigin)
    moved()
  }

  override func constrainBoundsRect(_ proposedBounds: NSRect) -> NSRect {
    var bounds = super.constrainBoundsRect(proposedBounds)
    guard let document = documentView?.frame else {
      return bounds
    }
    if bounds.width > document.width {
      bounds.origin.x = round((document.width - bounds.width) / 2)
    }
    if bounds.height > document.height {
      bounds.origin.y = round((document.height - bounds.height) / 2)
    }
    return bounds
  }
}
