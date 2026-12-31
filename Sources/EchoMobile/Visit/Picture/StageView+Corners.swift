#if os(iOS)
  import EchoUI
  import UIKit

  extension StageView {
    /// The card follows the drawn pointer, and stands afresh by what its still is of as that is made anew.
    func addCornerCard() {
      pane?.cornerStill.made = { [weak self] in
        self?.cornerCard.part = self?.pane?.region
        self?.cornerMoved()
      }
      marks.pointerMoved = { [weak self] in
        self?.pointerMoved(to: $0)
      }
    }

    /// Trackpad mode's pointer moved, or hid: under one of the glass's round corners in full screen, a card in from it
    /// shows what the pointer is on for as long as it is there (``StageCornerCard``).
    ///
    /// - Parameter point: Where its hot spot is, in the picture's own points; nil as it hides.
    func pointerMoved(to point: CGPoint?) {
      guard fills, let point, let pane, let layout, zooming.isIdle else {
        cornerCard.hide()
        return
      }
      let here = convert(point, from: canvas)
      let radius = corners.effectiveRadius(corner: .allCorners)
      let place = { [self] in convert(layout.layer(for: $0, snapped: true).frame, from: canvas) }
      // While the Mac has yet to send the corner's part, the pictures drawn now would leave the card bare.
      guard let corner = GlassCorners.corner(cutting: here, glass: bounds.size, radius: radius),
        GlassCorners.shows(corner, picture: place(pane.region), glass: bounds.size)
      else {
        cornerCard.hide()
        return
      }
      cornerCard.show(
        corner,
        glass: bounds.size,
        // The still on the card stands where it was made of, until one of the pictures drawn now takes its place.
        picture: place(cornerCard.isEmpty ? pane.region : cornerCard.part),
        pixels: pane.metalLayer.drawableSize,
        mark: (marks.pointer, here)
      )
    }

    /// The picture moved under the pointer, or the card's still was made anew.
    func cornerMoved() {
      if marks.showsPointer {
        pointerMoved(to: marks.pointer.position)
      }
    }
  }
#endif
