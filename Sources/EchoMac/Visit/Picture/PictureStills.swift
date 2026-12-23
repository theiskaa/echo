import EchoFront
import EchoUI
import EchoWire
import QuartzCore

/// The stills the picture's view shows of pictures no longer drawn: as a new generation of the picture starts, at
/// another size or showing another part of the display, the picture before stands where it showed while the layer waits
/// behind it, hidden, for the new generation's first picture, which then fades in over it; and the last picture of the
/// whole display lies under the layer, soft, while the other Mac sends only a part, so a quick scroll or zoom past the
/// sharp part shows it rather than an empty edge (``StillCover``). Neither is ever written anywhere, and both go with
/// their display and the visit. Like the layer, neither shows until the window is left out of the picture this Mac
/// shares, nor while the picture is covered from a viewer controlling this Mac, as both hold the other Mac's pixels.
final class PictureStills {
  /// What covers the picture now.
  private(set) var cover = StillCover<CGImage>()
  /// Whether the window is left out of the picture this Mac shares.
  private(set) var isLeftOut = false
  /// Whether the picture is covered from a viewer controlling this Mac.
  private(set) var isCovered = false
  // The part shown before the new generation, over that part.
  private let before = CALayer()
  // The last picture of the whole display.
  private let whole = CALayer()
  // The key the layer's fade in is under.
  private static let fadeIn = "fadeIn"

  /// Creates the stills, neither holding a picture.
  init() {
    for layer in [before, whole] {
      layer.isHidden = true
      layer.contentsGravity = .resize
      layer.minificationFilter = .linear
      layer.magnificationFilter = .linear
    }
  }

  /// Puts the stills under everything the picture's view holds, the whole picture under the part.
  ///
  /// - Parameter canvas: The layer that holds what the picture's view shows.
  func lie(in canvas: CALayer) {
    for layer in [before, whole] {
      canvas.insertSublayer(layer, at: .zero)
    }
  }

  /// A new generation started: the picture before stands where it showed, if a still of it could be made, and the
  /// layer hides behind the stills until the new generation's first picture is drawn.
  ///
  /// - Parameters:
  ///   - image: The still of the picture before; nil for none, which leaves the stills standing as they are.
  ///   - region: The part of the display it shows; nil for all of it.
  ///   - qp: How finely the picture it is of was encoded.
  ///   - picture: The layer the pictures are drawn in.
  ///   - frame: Where a part of the display stands in the picture's view.
  func stand(_ image: CGImage?, region: Region?, qp: UInt8, over picture: CALayer, frame: (Region?) -> CGRect) {
    cover.stand(image, region: region, qp: qp)
    Self.atOnce {
      picture.removeAnimation(forKey: Self.fadeIn)
      picture.opacity = .zero
      if let part = cover.before?.region {
        before.frame = frame(part)
      }
      whole.frame = frame(nil)
      show()
    }
  }

  /// The new generation's first picture is drawn: the layer fades in over the stills, or shows at once, and once it
  /// shows fully the still before goes, and the whole picture with it where the layer shows all of the display. Where
  /// nothing may show yet, the cover moves on at once and the layer stays hidden until it may.
  ///
  /// - Parameters:
  ///   - picture: The layer the pictures are drawn in.
  ///   - fades: Whether it fades in, else shows at once, as with less motion.
  func firstDrawn(in picture: CALayer, fades: Bool) {
    let shows = mayShow
    let stood = cover.firstDrawn()
    let done = { [weak self] in
      guard let self else {
        return
      }
      cover.faded(stood)
      Self.atOnce {
        self.show()
      }
    }
    guard shows, fades else {
      Self.atOnce {
        picture.opacity = shows ? 1 : .zero
      }
      done()
      return
    }
    let fade = CABasicAnimation(keyPath: #keyPath(CALayer.opacity))
    fade.fromValue = picture.presentation()?.opacity ?? picture.opacity
    fade.toValue = Float(1)
    fade.duration = Motion.crossFade
    fade.timingFunction = CAMediaTimingFunction(
      controlPoints: Float(Motion.curve.0),
      Float(Motion.curve.1),
      Float(Motion.curve.2),
      Float(Motion.curve.3)
    )
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    CATransaction.setCompletionBlock(done)
    picture.opacity = 1
    picture.add(fade, forKey: Self.fadeIn)
    CATransaction.commit()
  }

  /// Whether the layer waits behind the stills for a first picture.
  var hidesLayer: Bool {
    cover.live != .shown
  }

  /// Stands the stills where they show in the picture's view as laid out now.
  ///
  /// - Parameters:
  ///   - frame: Where a part of the display stands in the picture's view.
  ///   - region: The part the pictures drawn now show; nil for all of it.
  func place(_ frame: (Region?) -> CGRect, region: Region?) {
    cover.place(region)
    Self.atOnce {
      if let part = cover.before?.region {
        before.frame = frame(part)
      }
      whole.frame = frame(nil)
      show()
    }
  }

  /// The visit carries on in a new session: the stills stand until its first picture shows fully, then go.
  func carryOn() {
    cover.carryOn()
  }

  /// The window is left out of the picture this Mac shares, or a visit begins or ends and it waits to be: the layer
  /// and the stills that stand show from now, unless covered, the layer only once no first picture is awaited, or hide.
  ///
  /// - Parameters:
  ///   - leftOut: Whether it is left out.
  ///   - picture: The layer the pictures are drawn in.
  func leftOut(_ leftOut: Bool, over picture: CALayer) {
    isLeftOut = leftOut
    showOrHide(picture)
  }

  /// Covers the picture from a viewer controlling this Mac, or shows it again: the layer and the stills hide, and come
  /// back as they would stand by then.
  ///
  /// - Parameters:
  ///   - covered: Whether it is covered.
  ///   - picture: The layer the pictures are drawn in.
  func covered(_ covered: Bool, over picture: CALayer) {
    guard covered != isCovered else {
      return
    }
    isCovered = covered
    showOrHide(picture)
  }

  /// Lets go of both stills, as another display shows, and hides the layer, which holds a picture of the display
  /// before, until the next generation's first picture is drawn.
  ///
  /// - Parameter picture: The layer the pictures are drawn in.
  func blank(over picture: CALayer) {
    cover.blank()
    Self.atOnce {
      show()
      picture.removeAnimation(forKey: Self.fadeIn)
      picture.opacity = .zero
    }
  }

  /// Lets go of both stills, as their visit goes, and shows the layer where it may show.
  ///
  /// - Parameter picture: The layer the pictures are drawn in.
  func forget(over picture: CALayer) {
    cover.forget()
    Self.atOnce {
      show()
      picture.removeAnimation(forKey: Self.fadeIn)
      picture.opacity = mayShow ? 1 : .zero
    }
  }

  /// Whether a still shows now: the part before, or the whole picture.
  var shows: Bool {
    !before.isHidden || !whole.isHidden
  }

  // Whether the layer and the stills may show.
  private var mayShow: Bool {
    isLeftOut && !isCovered
  }

  // The layer and the stills that stand show, the layer only once no first picture is awaited, or hide. A fade in is
  // cut short: covered, the layer comes back without it.
  private func showOrHide(_ picture: CALayer) {
    Self.atOnce {
      show()
      if !mayShow || cover.live != .hidden {
        picture.removeAnimation(forKey: Self.fadeIn)
        picture.opacity = mayShow ? 1 : .zero
      }
    }
  }

  // Each still holds what covers the picture now, and shows while it does and may.
  private func show() {
    before.contents = cover.before?.still
    whole.contents = cover.whole
    before.isHidden = !mayShow || cover.before == nil
    whole.isHidden = !mayShow || !cover.showsWhole
  }

  // Changes layers at once, without the implicit animations a layer's changes get.
  private static func atOnce(_ change: () -> Void) {
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    change()
    CATransaction.commit()
  }
}
