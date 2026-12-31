#if os(iOS)
  import EchoFront
  import EchoUI
  import UIKit

  extension StageView {
    /// Keeps the caret in sight above what covers the picture's foot, and clear of Echo's keyboard floating over it
    /// (``CaretMove``): where it went past the band of what shows, from the caret kept in sight before, says where it
    /// comes back to. The view moves there on the follow spring, which a new caret redirects from its own speed; at
    /// once with Reduce Motion. The Mac is asked for where it comes to rest as it does, and on the way only where
    /// the caret leaves the pictures drawn now, or what shows leaves what is drawn, so typing along a line restarts no
    /// picture for each place the view passes. While the zoom to type settles, it is where that comes to rest that
    /// keeps the caret in sight (``reaim()``), so the two never pull apart.
    ///
    /// - Parameter caret: The caret, as shares of the display.
    func follow(caret: CGRect) {
      let last = keptCaret
      keptCaret = caret
      if zooming.settle?.mover == .typing {
        reaim()
        return
      }
      guard zooming.isIdle, !scroller.isDragging, let layout, !layout.fits else {
        return
      }
      let size = layout.size
      let from = following?.spring.target ?? scroller.contentOffset
      let shown = CGRect(origin: CGPoint(x: from.x, y: from.y + coverTop), size: uncovered.size)
      let floating = floatingOver(uncovered.origin)
      guard
        let moved = CaretMove.shown(
          keeping: CaretMove.box(caret, on: size),
          after: last.map { CaretMove.box($0, on: size) },
          in: shown,
          picture: size,
          over: pane?.windowTypedIn.map { CaretMove.box($0.place, on: size) },
          clearOf: floating,
          look: .tokens
        )
      else {
        return
      }
      let target = layout.offset(CGPoint(x: moved.x, y: moved.y - coverTop), room: uncovered.size)
      guard !marks.reduceMotion else {
        scroll(to: target, by: .typing)
        rests(at: target)
        return
      }
      let now = scroller.contentOffset
      moves(to: target, heading: Self.way(CGVector(dx: target.x - now.x, dy: target.y - now.y)), live: caret)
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
        self.rests(at: following.spring.position)
      }
    }

    /// The view kept on the caret stops where it is, as a finger lands or the person pans.
    func stopFollowing() {
      following = nil
      followTicks.stop()
    }

    /// The pointer moves the view, pushing or gliding it: the caret isn't followed until the person types or brings the
    /// keyboard up, so the two never pull the view apart. Unlike a pan, the zoom to type still goes back as the
    /// keyboard goes. A window the picture went to isn't gone back to by itself.
    func pointerMovesView() {
      stopFollowing()
      pane?.caretFollow.pointerMoved()
      pane?.windowAim.pushed()
    }

    /// A finger landed while the view moved to keep the caret in sight: it stops where it is, and the Mac, asked for
    /// where it was going, is asked for what shows where it stopped.
    func followCut() {
      guard following != nil else {
        return
      }
      stopFollowing()
      rests(at: scroller.contentOffset)
    }

    /// Where Echo's keyboard floats over what shows of the picture, from its top left at `origin` on the stage, in
    /// points; nil while it is docked or down.
    ///
    /// - Parameter origin: Where what shows starts, on the stage.
    /// - Returns: The keyboard's frame there.
    func floatingOver(_ origin: CGPoint) -> CGRect? {
      pane?.floating.map { frame in
        convert(frame, from: nil)
          .offsetBy(dx: -origin.x, dy: -origin.y)
      }
    }
  }
#endif
