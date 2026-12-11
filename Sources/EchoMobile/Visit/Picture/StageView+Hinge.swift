#if os(iOS)
  import UIKit

  extension StageView {
    /// Follows the device's hinge while the stage shows, where the system has one to tell: only how it is folded,
    /// never its angle, which holds the viewport through a fold (``StagePane/folded(_:)``).
    func followHinge() {
      guard #available(iOS 27.1, *) else {
        return
      }
      let hinge = UIHingeInteraction { [weak self] _, update in
        self?.pane?.folded(Self.fold(update.hinge?.status))
      }
      addInteraction(hinge)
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
