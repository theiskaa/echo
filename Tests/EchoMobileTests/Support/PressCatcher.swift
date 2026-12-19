#if os(iOS)
  import UIKit

  /// A view that keeps the presses the view inside it passed on, and passes none further.
  final class PressCatcher: UIView {
    /// The presses that went down, a set for each time some were passed on.
    private(set) var began: [Set<UIPress>] = []
    /// The presses that came up.
    private(set) var ended: [Set<UIPress>] = []
    /// The presses that were cancelled.
    private(set) var cancelled: [Set<UIPress>] = []

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
      began.append(presses)
    }

    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
      ended.append(presses)
    }

    override func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
      cancelled.append(presses)
    }
  }
#endif
