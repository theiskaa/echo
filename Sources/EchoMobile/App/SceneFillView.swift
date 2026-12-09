#if os(iOS)
  import UIKit

  /// Reads whether the window it is in fills its screen (``SceneFill``), and says so as it joins a window and each
  /// time the answer changes. It is laid out whenever its window's room changes, as the device turns, the window is
  /// made smaller or put beside another app, or the device folds, and reads again each time.
  final class SceneFillView: UIView {
    private let report: (Bool) -> Void
    // What it last said, so the same answer is said once.
    private var said: Bool?

    /// Creates the view.
    ///
    /// - Parameter report: Receives whether the window fills its screen.
    init(report: @escaping (Bool) -> Void) {
      self.report = report
      super.init(frame: .zero)
      isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    override func didMoveToWindow() {
      super.didMoveToWindow()
      setNeedsLayout()
    }

    override func layoutSubviews() {
      super.layoutSubviews()
      guard let window, let screen = window.windowScene?.screen else {
        return
      }
      let fills = SceneFill.fills(window: window.bounds.size, screen: screen.bounds.size)
      guard fills != said else {
        return
      }
      said = fills
      report(fills)
    }
  }
#endif
