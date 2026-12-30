#if os(iOS)
  import UIKit

  /// Holds off iPadOS's swipe in from the left edge, which brings the list of Macs in over the page, while the picture
  /// fills the glass: the left edge then brings what the person has it bring. It gives the swipe back as full screen
  /// ends or the stage goes.
  @MainActor
  final class SidebarSwipeHold {
    private weak var held: UISplitViewController?

    isolated deinit {
      hold(nil)
    }

    /// Holds off a split view's swipe, and gives back the one it held before.
    ///
    /// - Parameter split: The split view; nil for none.
    func hold(_ split: UISplitViewController?) {
      if held !== split {
        held?.presentsWithGesture = true
        held = split
      }
      split?.presentsWithGesture = false
    }
  }
#endif
