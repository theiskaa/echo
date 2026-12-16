import EchoFront
import EchoUI
import EchoWire
import QuartzCore

/// The stills the picture's view shows of pictures no longer drawn while it is zoomed: as a new generation of the
/// picture shows another part of the display, the part shown before stands where it showed while the layer waits
/// behind it, hidden, for the new generation's first picture, which then fades in over it; and the last picture of the
/// whole display lies under the layer, soft, while the other Mac sends only a part, so a quick scroll or zoom past the
/// sharp part shows it rather than an empty edge (``StillCover``). Neither is ever written anywhere, and both go with
/// their display and the visit.
final class PictureStills {
  /// What covers the picture now.
  private(set) var cover = StillCover<CGImage>()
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
  /// - Parameter canvas: The picture's view's layer.
  func lie(in canvas: CALayer) {
    for layer in [before, whole] {
      canvas.insertSublayer(layer, at: .zero)
    }
  }

  /// A new generation shows another part: the picture before stands where it showed, if a still of it could be made,
  /// and the layer hides behind the stills until the new generation's first picture is drawn.
  ///
  /// - Parameters:
  ///   - image: The still of the picture before; nil for none, which leaves the stills standing as they are.
  ///   - region: The part of the display it shows; nil for all of it.
  ///   - picture: The layer the pictures are drawn in.
  ///   - frame: Where a part of the display stands in the picture's view.
  func stand(_ image: CGImage?, region: Region?, over picture: CALayer, frame: (Region?) -> CGRect) {
    cover.stand(image, region: region)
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

  /// The new generation's first picture is drawn: the layer fades in over the stills, and once it shows fully the
  /// still before goes, and the whole picture with it where the layer shows all of the display. Where the layer may not
  /// show yet, as while the window isn't left out of the picture this Mac shares, the stills go and it stays hidden.
  ///
  /// - Parameters:
  ///   - picture: The layer the pictures are drawn in.
  ///   - shows: Whether the layer may show now.
  ///   - reduceMotion: Whether the person asked for less motion, so the layer shows at once.
  func firstDrawn(in picture: CALayer, shows: Bool, reduceMotion: Bool) {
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
    guard shows, !reduceMotion else {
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

  /// Lets go of both stills, as their display or visit goes, and shows the layer where it may show.
  ///
  /// - Parameters:
  ///   - picture: The layer the pictures are drawn in.
  ///   - shows: Whether the layer may show now.
  func forget(over picture: CALayer, shows: Bool) {
    cover.forget()
    Self.atOnce {
      show()
      picture.removeAnimation(forKey: Self.fadeIn)
      if shows {
        picture.opacity = 1
      }
    }
  }

  // Each still holds what covers the picture now, and shows while it does.
  private func show() {
    before.contents = cover.before?.still
    whole.contents = cover.whole
    before.isHidden = cover.before == nil
    whole.isHidden = !cover.showsWhole
  }

  // Changes layers at once, without the implicit animations a layer's changes get.
  private static func atOnce(_ change: () -> Void) {
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    change()
    CATransaction.commit()
  }
}
