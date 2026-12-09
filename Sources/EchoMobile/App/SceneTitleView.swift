#if os(iOS)
  import EchoUI
  import UIKit

  /// Tells the window's scene what the system shows of it: its title, in the app switcher and the window's menus, and
  /// the least size its window may be made, where windows can be resized at all. Both are told as it joins a window,
  /// and the title again each time it changes.
  final class SceneTitleView: UIView {
    /// The scene's title; nil for the app's name.
    var title: String? {
      didSet {
        if title != oldValue {
          tell()
        }
      }
    }

    /// Creates the view.
    ///
    /// - Parameter title: The scene's title; nil for the app's name.
    init(title: String?) {
      self.title = title
      super.init(frame: .zero)
      isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    override func didMoveToWindow() {
      super.didMoveToWindow()
      window?.windowScene?.sizeRestrictions?.minimumSize = MainLayout.leastSize
      tell()
    }

    private func tell() {
      window?.windowScene?.title = title
    }
  }
#endif
