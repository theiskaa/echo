#if os(iOS)
  import QuartzCore
  import UIKit

  /// The screen's refreshes, for what the stage steps while it runs, as a coast or a glide: from the window's scene
  /// where the system offers it, and otherwise from a display link of its own, at most 60 times a second either way, as
  /// most Macs' displays refresh 60 times a second. It runs only between ``start(in:)`` and ``stop()``.
  final class StageTicker: NSObject {
    // At most 60 refreshes a second, and no fewer than 30, which still steps smoothly.
    private static let fewest: Float = 30
    private static let most: Float = 60

    /// Called on each refresh while it runs, with the link, whose times are the refresh's.
    var tick: (CADisplayLink) -> Void = { _ in }
    private var link: CADisplayLink?

    /// Starts it, if it isn't running.
    ///
    /// - Parameter scene: The scene of the window the stage is in.
    func start(in scene: UIWindowScene?) {
      guard link == nil else {
        return
      }
      var made: CADisplayLink?
      if #available(SceneDisplayLink , *) {
        made = scene?.displayLink(target: self, selector: #selector(step(_:)))
      }
      let link = made ?? CADisplayLink(target: self, selector: #selector(step(_:)))
      link.preferredFrameRateRange = CAFrameRateRange(minimum: Self.fewest, maximum: Self.most, preferred: Self.most)
      link.add(to: .main, forMode: .common)
      self.link = link
    }

    /// Stops it.
    func stop() {
      link?.invalidate()
      link = nil
    }

    @objc private func step(_ link: CADisplayLink) {
      tick(link)
    }
  }
#endif
