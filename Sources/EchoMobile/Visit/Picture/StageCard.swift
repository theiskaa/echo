#if os(iOS)
  import EchoUI
  import UIKit

  /// The picture's card as the stage draws it, round what shows of the picture, so it follows a zoom as the fingers
  /// move it without the window laying anything out: hugging a picture shorter than its room, and becoming the room as
  /// the picture fills it. Its face and shadow stand under the picture, its hairline edge over it, and its shape cuts
  /// the picture, at the picture's corner, as the window's card has them. It casts no shadow while the trackpad stands
  /// under it, so the pad's face stays even, top to bottom. Neither takes a touch.
  @MainActor
  final class StageCard {
    /// The card's face and its shadow, under the picture.
    let ground = UIView()
    /// Its hairline edge, over the picture.
    let edge = UIView()
    /// Its shape, which the picture's scroll view shows only inside, so a picture shorter than its room has the card's
    /// corner at its foot too. A view, so it moves in the animation the card moves in, as the face and the edge do.
    let clip = UIView()
    /// Whether the picture stands on no card, as one that fills the glass: square, with no edge.
    var isBare = false {
      didSet {
        guard isBare != oldValue else {
          return
        }
        let corner = isBare ? .zero : MainLayout.screenRadius
        for view in [ground, edge, clip] {
          view.layer.cornerRadius = corner
        }
        edge.isHidden = isBare
      }
    }
    // The size the shadow's shape was made for, made again only as it changes.
    private var shadowSize: CGSize?

    /// Creates the card, with no frame yet.
    init() {
      for view in [ground, edge] {
        view.isUserInteractionEnabled = false
        view.layer.cornerRadius = MainLayout.screenRadius
        view.layer.cornerCurve = .continuous
      }
      clip.backgroundColor = .black
      clip.layer.cornerRadius = MainLayout.screenRadius
      clip.layer.cornerCurve = .continuous
      ground.layer.shadowOffset = CGSize(width: .zero, height: StageCardLook.shadowDrop)
      ground.layer.shadowRadius = StageCardLook.shadowRadius
      edge.layer.borderWidth = StageCardLook.edgeWidth
      ground.registerForTraitChanges([UITraitUserInterfaceStyle.self, UITraitAccessibilityContrast.self]) {
        [weak self] (view: UIView, _) in
        self?.colour(view.traitCollection)
      }
      colour(ground.traitCollection)
    }

    /// Where it stands round what shows of the picture, on the stage, as it stands at rest; empty before it stands.
    var frame: CGRect {
      ground.frame
    }

    /// Stands the card round what shows of the picture: its face, edge, shape and shadow all at once, or all in the
    /// animation it is told in, which UIKit carries each of.
    ///
    /// - Parameters:
    ///   - frame: Where, on the stage.
    ///   - clipped: The same, in the scroll view's own space, which scrolls with it.
    ///   - shadowed: Whether it casts its shadow: not while the trackpad stands under it.
    func place(_ frame: CGRect, clipped: CGRect, shadowed: Bool) {
      ground.layer.shadowOpacity = shadowed && !isBare ? 1 : .zero
      ground.frame = frame
      edge.frame = frame
      clip.frame = clipped
      guard shadowSize != frame.size else {
        return
      }
      shadowSize = frame.size
      let bounds = CGRect(origin: .zero, size: frame.size)
      ground.layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: MainLayout.screenRadius).cgPath
    }

    // The card's colours in the appearance and contrast shown.
    private func colour(_ traits: UITraitCollection) {
      ground.backgroundColor = UIColor(StageCardLook.ground)
      ground.layer.shadowColor =
        UIColor(StageCardLook.shadow)
        .resolvedColor(with: traits)
        .cgColor
      edge.layer.borderColor =
        UIColor(StageCardLook.edge)
        .resolvedColor(with: traits)
        .cgColor
    }
  }
#endif
