#if os(iOS)
  import EchoUI
  import UIKit

  /// The way into full screen and out of it, as one move of the whole window: the page as it was, kept as a snapshot,
  /// and the page as it is now lie over each other so the Mac's picture on both is one picture, which grows until it
  /// fills the glass, the bar and the keys leaving past its edges with it, or shrinks back onto its card. Both are only
  /// scaled as they are drawn, so nothing is laid out on the way, and a touch is the new page's from the start. As it
  /// grows, the new page's picture shows past the glass's edges too, so it alone is seen from edge to edge, rather than
  /// its middle inside the old one. The Mac's pointer keeps its size on the way, and the map comes as the picture
  /// lands, rather than small. It waits under the snapshot, a few refreshes at most, until the new page has laid out.
  /// With Reduce Motion the snapshot only fades.
  final class StageFlight {
    private let frames = StageTicker(rates: StageTicker.top)
    // The page as it was, over the window, while one flies.
    private var past: UIView?
    // The stage on the new page, while one flies.
    private weak var stage: StageView?
    // What cuts the new page's picture to the glass, none of which does while it grows.
    private var uncut: [(view: UIView, clips: Bool, mask: UIView?)] = []
    /// Where the display is seen while it waits for the new page, under the snapshot; nil while none waits.
    private(set) var waitsAt: CGRect?
    // Told apart from one that took its place, as each ends.
    private var flown = 0

    /// Begins one, in place of one under way, before anything of the new page is laid out. Turned round on the way, it
    /// starts from where the picture is seen, or where it still waits.
    ///
    /// - Parameters:
    ///   - window: The window.
    ///   - fills: Whether the picture comes to fill the glass, rather than leaving it.
    ///   - reduced: Whether Reduce Motion is on.
    ///   - from: Where the whole display was in the window.
    ///   - place: Where it is on the page as laid out now; nil while it is nowhere.
    func begins(in window: UIWindow, fills: Bool, reduced: Bool, from: CGRect, place: @escaping () -> CGRect?) {
      let (turned, from) = (past != nil, waitsAt ?? from)
      ends()
      guard from.width > .zero, let past = window.snapshotView(afterScreenUpdates: false) else {
        return
      }
      lays(past, over: window)
      waitsAt = from
      if turned {
        // Seen at once: until the new page has laid out, the flight before would go on under it.
        CATransaction.flush()
      }
      // Where the page before has it, which a pinch may show it away from.
      let before = place()
      var last: CGRect?
      var waited = 0
      frames.tick = { [weak self, weak window] _ in
        let now = place()
        waited += 1
        guard waited > 1, now == last && now != before || waited == Self.mostWaits else {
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

    /// The page as it was lies over the window until the flight ends, taking no touch.
    ///
    /// - Parameters:
    ///   - past: The page as it was.
    ///   - window: The window.
    func lays(_ past: UIView, over window: UIWindow) {
      past.isUserInteractionEnabled = false
      past.accessibilityElementsHidden = true
      window.addSubview(past)
      self.past = past
    }

    /// Ends one under way: the new page stands as it is.
    func ends() {
      frames.stop()
      waitsAt = nil
      flown += 1
      if let window = past?.superview, let page = Self.page(of: window) {
        page.layer.removeAnimation(forKey: Self.move)
        page.layer.removeAnimation(forKey: Self.meets)
      }
      stage?.marks.pointer.removeAnimation(forKey: Self.move)
      stage?.map.layer.removeAnimation(forKey: Self.meets)
      for cut in uncut {
        cut.view.clipsToBounds = cut.clips
        cut.view.mask = cut.mask
      }
      uncut = []
      // The card may have come or gone on the way.
      stage?.cutToCard()
      stage = nil
      past?.removeFromSuperview()
      past = nil
    }

    /// Both pages move, the new one laid out, until the picture is where it goes.
    ///
    /// - Parameters:
    ///   - window: The window.
    ///   - fills: Whether the picture comes to fill the glass, rather than leaving it.
    ///   - reduced: Whether Reduce Motion is on.
    ///   - from: Where the whole display was in the window.
    ///   - to: Where it is on the new page.
    func flies(in window: UIWindow, fills: Bool, reduced: Bool, from: CGRect, to: CGRect) {
      guard let past, let page = Self.page(of: window) else {
        ends()
        return
      }
      waitsAt = nil
      // Growing, the new page comes over the old one; else the old one goes off the top of it. Either way one gives way
      // to the other while the two pictures are still as good as one size, so nothing else on them is seen twice.
      let covers = fills && to.width > from.width && !reduced
      stage = Self.stage(in: page)
      let flight = flown
      CATransaction.begin()
      CATransaction.setCompletionBlock { [weak self] in
        if self?.flown == flight {
          self?.ends()
        }
      }
      if covers {
        window.sendSubviewToBack(past)
        uncuts(page)
        stage?.map.layer.add(Self.lands(), forKey: Self.meets)
        page.layer.add(Self.fade(from: .zero, to: 1, over: Motion.glassMeets), forKey: Self.meets)
      } else {
        let lasts = reduced ? Motion.reducedDuration : Motion.glassMeets
        past.layer.add(Self.fade(from: 1, to: .zero, over: lasts), forKey: Self.meets)
        past.layer.opacity = .zero
      }
      if !reduced {
        let bounds = window.bounds
        let start = CATransform3DMakeAffineTransform(FlightPath.transform(from: to, to: from, in: bounds))
        let end = CATransform3DMakeAffineTransform(FlightPath.transform(from: from, to: to, in: bounds))
        page.layer.add(Self.spring(from: start, to: CATransform3DIdentity), forKey: Self.move)
        past.layer.add(Self.spring(from: CATransform3DIdentity, to: end), forKey: Self.move)
        past.layer.transform = end
        if let pointer = stage?.marks.pointer {
          let sized = CATransform3DScale(pointer.transform, 1 / start.m11, 1 / start.m22, 1)
          pointer.add(Self.spring(from: sized, to: pointer.transform), forKey: Self.move)
        }
      }
      CATransaction.commit()
    }

    // The picture on the page shows past the glass until the flight ends.
    private func uncuts(_ page: UIView) {
      guard let scroller = stage?.scroller else {
        return
      }
      uncut = sequence(first: scroller, next: { $0 === page ? nil : $0.superview })
        .filter { $0.clipsToBounds || $0.mask != nil }
        .map { ($0, $0.clipsToBounds, $0.mask) }
      for cut in uncut {
        cut.view.clipsToBounds = false
        cut.view.mask = nil
      }
    }

    private static func stage(in view: UIView) -> StageView? {
      view as? StageView
        ?? view.subviews.lazy
        .compactMap { stage(in: $0) }
        .first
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

    private static func fade(from start: Float, to end: Float, over seconds: Double) -> CAAnimation {
      let fade = CABasicAnimation(keyPath: #keyPath(CALayer.opacity))
      fade.fromValue = start
      fade.toValue = end
      fade.duration = seconds
      fade.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
      return fade
    }

    // Nothing until the picture has all but landed, then in.
    private static func lands() -> CAAnimation {
      let lands = CAKeyframeAnimation(keyPath: #keyPath(CALayer.opacity))
      lands.values = [Float.zero, Float.zero, Float(1)]
      lands.duration = Motion.glassFills
      return lands
    }

    private static let move = "flight"
    private static let meets = "flightFade"
    // How many refreshes the new page has to lay out, while the picture is where it was: two were enough on film, and
    // past this it flies to where it is.
    private static let mostWaits = 12
  }
#endif
