#if os(iOS)
  import EchoUI
  import UIKit

  /// The way into full screen and out of it, as one move of the whole window: the page as it was, kept as a snapshot,
  /// and the page as it is now lie over each other so the Mac's picture on both is one picture, which grows until it
  /// fills the glass, the bar and the keys leaving past its edges with it, or shrinks back onto its card. Both are only
  /// scaled as they are drawn, so nothing is laid out on the way, and a touch is the new page's from the start. It
  /// waits under the snapshot, a few refreshes at most, until the new page has laid out. With Reduce Motion the
  /// snapshot only fades.
  final class StageFlight {
    private let frames = StageTicker(rates: StageTicker.top)
    // The page as it was, over the window, while one flies.
    private var past: UIView?
    // Told apart from one that took its place, as each ends.
    private var flown = 0

    /// Begins one, in place of one under way, before anything of the new page is laid out.
    ///
    /// - Parameters:
    ///   - window: The window.
    ///   - fills: Whether the picture comes to fill the glass, rather than leaving it.
    ///   - reduced: Whether Reduce Motion is on.
    ///   - from: Where the whole display was in the window.
    ///   - place: Where it is on the page as laid out now; nil while it is nowhere.
    func begins(in window: UIWindow, fills: Bool, reduced: Bool, from: CGRect, place: @escaping () -> CGRect?) {
      ends()
      guard from.width > .zero, let past = window.snapshotView(afterScreenUpdates: false) else {
        return
      }
      past.isUserInteractionEnabled = false
      past.accessibilityElementsHidden = true
      window.addSubview(past)
      self.past = past
      var last: CGRect?
      var waited = 0
      frames.tick = { [weak self, weak window] _ in
        let now = place()
        waited += 1
        guard waited > 1, now == last || waited == Self.mostWaits else {
          last = now
          return
        }
        self?.frames.stop()
        if let window, let now, now.width > .zero {
          self?.flies(in: window, fills: fills, reduced: reduced, from: from, to: now)
        } else {
          self?.ends()
        }
      }
      frames.start(in: window.windowScene)
    }

    /// Ends one under way: the new page stands as it is.
    func ends() {
      frames.stop()
      flown += 1
      if let window = past?.superview, let page = Self.page(of: window) {
        page.layer.removeAnimation(forKey: Self.move)
      }
      past?.removeFromSuperview()
      past = nil
    }

    private func flies(in window: UIWindow, fills: Bool, reduced: Bool, from: CGRect, to: CGRect) {
      guard let past, let page = Self.page(of: window) else {
        ends()
        return
      }
      // Growing, the new page covers the old one as it comes; else the old one goes off the top of it.
      let covers = fills && to.width > from.width && !reduced
      let flight = flown
      CATransaction.begin()
      CATransaction.setCompletionBlock { [weak self] in
        if self?.flown == flight {
          self?.ends()
        }
      }
      if covers {
        window.sendSubviewToBack(past)
      } else {
        past.layer.add(Self.fade(reduced), forKey: Self.gone)
        past.layer.opacity = .zero
      }
      if !reduced {
        let bounds = window.bounds
        let start = CATransform3DMakeAffineTransform(FlightPath.transform(from: to, to: from, in: bounds))
        let end = CATransform3DMakeAffineTransform(FlightPath.transform(from: from, to: to, in: bounds))
        page.layer.add(Self.spring(from: start, to: CATransform3DIdentity), forKey: Self.move)
        past.layer.add(Self.spring(from: CATransform3DIdentity, to: end), forKey: Self.move)
        past.layer.transform = end
      }
      CATransaction.commit()
    }

    // The window's own page: everything of Echo's in it.
    private static func page(of window: UIView) -> UIView? {
      guard let root = (window as? UIWindow)?.rootViewController?.view else {
        return nil
      }
      return sequence(first: root, next: \.superview)
        .first { $0.superview === window }
    }

    private static func spring(from start: CATransform3D, to end: CATransform3D) -> CAAnimation {
      let spring = CASpringAnimation(perceptualDuration: Motion.glassFills, bounce: .zero)
      spring.keyPath = #keyPath(CALayer.transform)
      spring.fromValue = start
      spring.toValue = end
      spring.duration = spring.settlingDuration
      return spring
    }

    private static func fade(_ reduced: Bool) -> CAAnimation {
      let fade = CABasicAnimation(keyPath: #keyPath(CALayer.opacity))
      fade.fromValue = Float(1)
      fade.toValue = Float.zero
      fade.duration = reduced ? Motion.reducedDuration : Motion.glassFills
      fade.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
      return fade
    }

    private static let move = "flight"
    private static let gone = "flightFade"
    // How many refreshes the new page has to lay out: two were enough on film, and past this it flies to where it is.
    private static let mostWaits = 12
  }
#endif
