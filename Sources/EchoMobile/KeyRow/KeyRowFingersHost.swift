#if os(iOS)
  import EchoUI
  import UIKit

  /// An empty view that puts the watch of fingers on the keys row's keys (``KeyRowFingers``) on the window it is in,
  /// and takes it off as it leaves.
  final class KeyRowFingersHost: UIView {
    private let fingers: KeyRowFingers

    init(feed: KeyRowPressFeed) {
      fingers = KeyRowFingers(feed: feed)
      super.init(frame: .zero)
      isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    override func didMoveToWindow() {
      super.didMoveToWindow()
      fingers.view?.removeGestureRecognizer(fingers)
      window?.addGestureRecognizer(fingers)
    }
  }
#endif
