import EchoFront
import EchoUI
import EchoWire
import QuartzCore

/// The stills the stage shows of pictures no longer drawn, the pane's own, both in the picture's own view, so a
/// zoom's transform moves them with the layer. As a new generation starts, the part shown before stands where it
/// showed while the layer waits behind it, hidden, for the new generation's first picture, which then fades in over
/// it: the layer never shows the picture before at the new place, nor the new picture before it is drawn. And the last
/// picture of the whole display stays under the layer, soft, while the Mac sends only a part and all through a swap,
/// so a quick pan or zoom past the sharp part, or a return to Fit, shows it rather than an empty edge (``StillCover``);
/// each session of a zoomed picture begins with one (``WholeFirst``).
/// Neither is ever written anywhere, both go with their display, and both hide with the layer as the scene goes to the
/// background, so the snapshot the system keeps of the app holds neither.
final class StageStills {
  /// What covers the picture now.
  private(set) var cover = StillCover<CGImage>()
  // The part shown before the new generation, over that part.
  private let before = CALayer()
  // The last picture of the whole display.
  private let whole = CALayer()
  // Whether the scene is hidden, when neither still shows whatever it holds.
  private var away = false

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

  /// A new generation started: the picture before stands where it showed, if a still of it could be made, and the
  /// layer hides behind the stills until the new generation's first picture is drawn.
  ///
  /// - Parameters:
  ///   - image: The still of the picture before; nil for none, which leaves the stills standing as they are.
  ///   - region: The part of the display it shows; nil for all of it.
  ///   - qp: How finely the picture it is of was encoded.
  ///   - showed: Whether the picture it is of showed, rather than waited behind the stills.
  ///   - isNew: Whether it is known to be of the session under way.
  ///   - picture: The layer the pictures are drawn in.
  func stand(
    _ image: CGImage?,
    region: Region?,
    qp: UInt8 = .zero,
    showed: Bool = true,
    isNew: Bool = false,
    over picture: CALayer
  ) {
    cover.stand(image, region: region, qp: qp, showed: showed, isNew: isNew)
    CALayer.atOnce {
      picture.endFadeIn()
      picture.opacity = .zero
      show()
    }
  }

  /// The new generation's first picture is drawn: the layer fades in over the stills, or shows at once, and once it
  /// shows fully the still before goes, and the whole picture with it where the layer shows all of the display.
  ///
  /// - Parameters:
  ///   - picture: The layer the pictures are drawn in.
  ///   - fades: Whether it fades in, else shows at once.
  func firstDrawn(in picture: CALayer, fades: Bool = true) {
    let stood = cover.firstDrawn()
    let done = { [weak self] in
      guard let self else {
        return
      }
      cover.faded(stood)
      CALayer.atOnce {
        show()
      }
    }
    guard fades else {
      CALayer.atOnce {
        picture.endFadeIn()
        picture.opacity = 1
      }
      done()
      return
    }
    picture.fadeIn(done: done)
  }

  /// Stands the stills where they show in the picture's view as laid out now.
  ///
  /// - Parameters:
  ///   - frame: Where a part of the display stands in the picture's view; nil for all of it.
  ///   - region: The part the pictures drawn now show; nil for all of it.
  func place(_ frame: (Region?) -> CGRect, region: Region?) {
    cover.place(region)
    CALayer.atOnce {
      if let part = cover.before?.region {
        before.frame = frame(part)
      }
      whole.frame = frame(nil)
      show()
    }
  }

  /// Hides both stills as the scene goes to the background, in the step that hides the layer, and shows those that
  /// stand once it is back.
  ///
  /// - Parameter hidden: Whether the scene hides.
  func hide(_ hidden: Bool) {
    away = hidden
    CALayer.atOnce {
      show()
    }
  }

  /// The visit carries on in a new session: the stills stand until its first picture shows fully, then go.
  func carryOn() {
    cover.carryOn()
  }

  /// Lets go of both stills, as a message stands in the picture's place or goes, and leaves the layer as it is.
  func drop() {
    cover.drop()
    CALayer.atOnce {
      show()
    }
  }

  /// Lets go of both stills, as another display shows, and hides the layer, which holds a picture of the display
  /// before, until the next generation's first picture is drawn.
  ///
  /// - Parameter picture: The layer the pictures are drawn in.
  func blank(over picture: CALayer) {
    cover.blank()
    CALayer.atOnce {
      show()
      picture.endFadeIn()
      picture.opacity = .zero
    }
  }

  /// Lets go of both stills, as their display or visit goes, and shows the layer.
  ///
  /// - Parameter picture: The layer the pictures are drawn in.
  func forget(over picture: CALayer) {
    cover.forget()
    CALayer.atOnce {
      show()
      picture.endFadeIn()
      picture.opacity = 1
    }
  }

  // Each still holds what covers the picture now, and shows while it does and the scene isn't hidden.
  private func show() {
    before.contents = cover.before?.still
    whole.contents = cover.whole
    before.isHidden = away || cover.before == nil
    whole.isHidden = away || !cover.showsWhole
  }
}
