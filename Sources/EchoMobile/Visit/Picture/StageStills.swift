#if os(iOS)
  import EchoUI
  import EchoWire
  import QuartzCore

  /// The stills the stage shows of pictures no longer drawn, both in the picture's own view, so a zoom's transform
  /// moves them with the layer. As a new generation starts, the picture before stands where it showed while the layer
  /// waits behind it, hidden, for the new generation's first picture, which then fades in over it: the layer never
  /// shows the picture before at the new place, nor the new picture before it is drawn. And the last picture of the
  /// whole display stays under the layer, soft, while the Mac sends only a part, so a quick pan or zoom past the sharp
  /// part shows it rather than an empty edge. Neither is ever written anywhere, and both go with their display.
  @MainActor
  final class StageStills {
    // The picture before the new generation, over the part it showed.
    private let before = CALayer()
    // The last picture of the whole display.
    private let whole = CALayer()
    // The part of the display the picture before showed; nil for all of it.
    private var beforeRegion: Region?
    // The part the pictures drawn now show, as last placed; nil for all of it.
    private var region: Region?
    // Counts each still stood, so a fade's end that a newer still overtook leaves that one.
    private var stood = 0
    // The key the layer's fade in is under.
    private static let fade = "fade"

    /// Puts the stills under everything the picture's view holds.
    ///
    /// - Parameter canvas: The picture's view's layer.
    init(in canvas: CALayer) {
      for layer in [before, whole] {
        layer.isHidden = true
        layer.contentsGravity = .resize
        layer.minificationFilter = .linear
        layer.magnificationFilter = .linear
        canvas.insertSublayer(layer, at: .zero)
      }
    }

    /// A new generation started: the picture before stands where it showed, if a still of it could be made, and the
    /// layer hides behind it until the new generation's first picture is drawn.
    ///
    /// - Parameters:
    ///   - image: The still of the picture before; nil for none.
    ///   - region: The part of the display it shows; nil for all of it.
    ///   - picture: The layer the pictures are drawn in.
    func stand(_ image: CGImage?, region: Region?, over picture: CALayer) {
      stood += 1
      at {
        picture.removeAnimation(forKey: Self.fade)
        picture.opacity = .zero
        before.contents = image
        before.isHidden = image == nil
        beforeRegion = region
      }
    }

    /// The new generation's first picture is drawn: the layer fades in over the still, which then goes; a still of the
    /// whole display stays under the layer as the last whole picture.
    ///
    /// - Parameter picture: The layer the pictures are drawn in.
    func firstDrawn(in picture: CALayer) {
      let stood = stood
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
      CATransaction.setCompletionBlock { [weak self] in
        guard let self, self.stood == stood else {
          return
        }
        settle()
      }
      picture.opacity = 1
      picture.add(fade, forKey: Self.fade)
      CATransaction.commit()
    }

    /// Stands the stills where they show in the picture's view as laid out now, the last whole picture only while the
    /// pictures drawn show a part.
    ///
    /// - Parameters:
    ///   - frame: Where a part of the display stands in the picture's view; nil for all of it.
    ///   - region: The part the pictures drawn now show; nil for all of it.
    func place(_ frame: (Region?) -> CGRect, region: Region?) {
      self.region = region
      at {
        before.frame = frame(beforeRegion)
        whole.frame = frame(nil)
        whole.isHidden = region == nil || whole.contents == nil
      }
    }

    /// Lets go of both stills, as their display or visit goes, and shows the layer.
    ///
    /// - Parameter picture: The layer the pictures are drawn in.
    func forget(over picture: CALayer) {
      stood += 1
      at {
        before.contents = nil
        before.isHidden = true
        whole.contents = nil
        whole.isHidden = true
        picture.removeAnimation(forKey: Self.fade)
        picture.opacity = 1
      }
    }

    // The fade ended: a still of the whole display becomes the last whole picture, and the still before goes.
    private func settle() {
      at {
        if beforeRegion == nil, let contents = before.contents {
          whole.contents = contents
          whole.isHidden = region == nil
        }
        before.contents = nil
        before.isHidden = true
      }
    }

    // Changes the layers at once, without the implicit animations a layer's changes get.
    private func at(_ change: () -> Void) {
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      change()
      CATransaction.commit()
    }
  }
#endif
