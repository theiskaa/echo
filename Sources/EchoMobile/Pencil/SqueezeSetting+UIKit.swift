#if os(iOS)
  import UIKit

  extension SqueezeSetting {
    /// The person's squeeze setting as UIKit gives it: every tool's action stands for Echo's own, as the Mac's picture
    /// has no tools.
    init(_ action: UIPencilPreferredAction) {
      switch action {
      case .runSystemShortcut:
        self = .runShortcut
      case .ignore:
        self = .ignore
      default:
        self = .secondaryClick
      }
    }
  }
#endif
