#if os(iOS)
  import UIKit

  extension StageView {
    /// Follows the device's hinge while a visit is under way, where the system has one to tell: only how it is folded,
    /// never its angle, which holds the viewport through a fold (``StagePane/folded(_:)``). An update that names no
    /// fold says nothing, so the fold before it stands. A resting hinge keeps telling its fold, so between visits it
    /// isn't followed, and only then is the fold last read forgotten: the next visit's first holds nothing.
    ///
    /// - Parameter follows: Whether a visit is under way.
    func followHinge(_ follows: Bool) {
      guard #available(iOS 27.1, *) else {
        return
      }
      let hinge = interactions.first { $0 is UIHingeInteraction }
      if follows, hinge == nil {
        addInteraction(
          UIHingeInteraction { [weak self] _, update in
            if let fold = Self.fold(update.hinge?.status) {
              self?.pane?.folded(fold)
            }
          }
        )
      } else if !follows, let hinge {
        removeInteraction(hinge)
        pane?.folded(nil)
      }
    }

    // How a hinge's status says it is folded; nil for none, or one the system doesn't know.
    @available(iOS 27.1, *)
    private static func fold(_ status: UIHinge.Status?) -> FoldHold.Fold? {
      switch status {
      case .closed: .closed
      case .partiallyOpen: .half
      case .fullyOpen: .open
      case .unknown, nil: nil
      @unknown default: nil
      }
    }
  }
#endif
