#if os(iOS)
  import EchoUI
  import UIKit

  /// An empty view that puts the watch of fingers on the keys row's keys (``KeyRowFingers``) on the window it is in,
  /// and takes it off as it leaves. Each time every finger has lifted it puts a new watch in the old one's place: iOS
  /// readies gestures that wait on one another for the next touch only once all of them are over, and this one never
  /// is, so left in place it can hold the trackpad's gestures dead until Echo is closed.
  final class KeyRowFingersHost: UIView {
    private let feed: KeyRowPressFeed
    private var fingers: KeyRowFingers

    init(feed: KeyRowPressFeed) {
      self.feed = feed
      fingers = KeyRowFingers(feed: feed)
      super.init(frame: .zero)
      isUserInteractionEnabled = false
      follow()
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

    /// Puts a new watch in the old one's place, unless a finger holds a key.
    func renew() {
      guard !fingers.holdsKey else {
        return
      }
      fingers.letGo()
      fingers.view?.removeGestureRecognizer(fingers)
      fingers = KeyRowFingers(feed: feed)
      follow()
      window?.addGestureRecognizer(fingers)
    }

    private func follow() {
      fingers.rested = { [weak self] in
        // Unstructured: the touch event is still being told to the other gestures, so the watch goes a turn later. It
        // runs to its end on its own, and does nothing with a finger on a key again.
        Task { self?.renew() }
      }
    }
  }
#endif
