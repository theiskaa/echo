import AppKit
import EchoFront
import EchoUI
import QuartzCore

/// The picture at 100% moving by itself to keep the caret in sight, on the follow spring, stepped on the screen's own
/// refresh: a new place while it moves redirects it from its own speed, so typing fast never stutters. With Reduce
/// Motion it goes at once.
final class CaretScroll: NSObject {
  private weak var scroller: NSScrollView?
  private let reduceMotion: () -> Bool
  private var spring: FollowSpring?
  private var link: CADisplayLink?
  // The refresh the spring last stepped to.
  private var last: CFTimeInterval?

  /// Where the clip view is going, in the picture's points; nil while it rests.
  var target: CGPoint? {
    spring?.target
  }

  /// Creates it, at rest.
  ///
  /// - Parameters:
  ///   - scroller: The scroll view the picture moves in.
  ///   - reduceMotion: Whether the person asked for less motion; the system's setting unless a test says otherwise.
  init(
    _ scroller: NSScrollView,
    reduceMotion: @escaping () -> Bool = { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
  ) {
    self.scroller = scroller
    self.reduceMotion = reduceMotion
  }

  /// Moves the clip view's origin to `origin` on the spring, or at once with Reduce Motion.
  ///
  /// - Parameter origin: Where, in the picture's points.
  func move(to origin: CGPoint) {
    guard let scroller, !reduceMotion() else {
      jump(to: origin)
      return
    }
    if spring != nil {
      spring?.aim(at: origin)
      return
    }
    spring = FollowSpring(from: scroller.contentView.bounds.origin, to: origin, response: Motion.follow)
    last = nil
    link = scroller.displayLink(target: self, selector: #selector(step))
    link?.add(to: .main, forMode: .common)
  }

  /// Puts the clip view's origin at `origin` at once.
  ///
  /// - Parameter origin: Where, in the picture's points.
  func jump(to origin: CGPoint) {
    stop()
    place(origin)
  }

  /// Stops where it is.
  func stop() {
    link?.invalidate()
    link = nil
    spring = nil
    last = nil
  }

  @objc private func step(_ link: CADisplayLink) {
    guard var spring else {
      stop()
      return
    }
    let rests = spring.step(by: CGFloat(link.targetTimestamp - (last ?? link.timestamp)))
    last = link.targetTimestamp
    self.spring = spring
    place(spring.position)
    if rests {
      stop()
    }
  }

  private func place(_ origin: CGPoint) {
    guard let scroller else {
      return
    }
    scroller.contentView.scroll(to: origin)
    scroller.reflectScrolledClipView(scroller.contentView)
  }
}
