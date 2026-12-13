#if os(iOS)
  import EchoUI
  import UIKit

  extension StageView {
    /// Moves the view the least that keeps the caret in sight above what covers the picture's foot, and clear of Echo's
    /// keyboard floating over it (``CaretMove``), on the follow spring, which a new caret redirects from its own speed;
    /// at once with Reduce Motion. The Mac is asked once for where it comes to rest.
    ///
    /// - Parameter caret: The caret, as shares of the display.
    func follow(caret: CGRect) {
      guard zooming.isIdle, !scroller.isDragging, let layout, !layout.fits else {
        return
      }
      let size = layout.size
      let caret = CGRect(
        x: caret.minX * size.width,
        y: caret.minY * size.height,
        width: caret.width * size.width,
        height: caret.height * size.height
      )
      let from = following?.spring.target ?? scroller.contentOffset
      let shown = CGRect(origin: CGPoint(x: from.x, y: from.y + coverTop), size: uncovered.size)
      let floating = pane?.floating.map { frame in
        let here = convert(frame, from: nil)
        return here.offsetBy(dx: -uncovered.minX, dy: -uncovered.minY)
      }
      guard let moved = CaretMove.shown(keeping: caret, in: shown, picture: size, clearOf: floating) else {
        return
      }
      let target = layout.offset(CGPoint(x: moved.x, y: moved.y - coverTop), room: uncovered.size)
      rests(at: target)
      guard !marks.reduceMotion else {
        scroller.contentOffset = target
        return
      }
      if var following {
        following.spring.aim(at: target)
        self.following = following
      } else {
        following = (FollowSpring(from: scroller.contentOffset, to: target, response: Motion.follow), nil)
        followTicks.start(in: window?.windowScene)
      }
    }

    /// Steps the view kept on the caret to a refresh.
    ///
    /// - Parameter link: The refresh.
    func stepFollow(_ link: CADisplayLink) {
      // A zoom under way, as a trackpad's pinch, which lands no finger, moves the view alone.
      guard var following, zooming.isIdle else {
        stopFollowing()
        return
      }
      let elapsed = link.targetTimestamp - (following.last ?? link.timestamp)
      let rests = following.spring.step(by: elapsed)
      following.last = link.targetTimestamp
      self.following = rests ? nil : following
      scroll(to: following.spring.position, by: .typing)
      if rests {
        followTicks.stop()
      }
    }

    /// The view kept on the caret stops where it is, as a finger lands or the person pans.
    func stopFollowing() {
      following = nil
      followTicks.stop()
    }
  }
#endif
