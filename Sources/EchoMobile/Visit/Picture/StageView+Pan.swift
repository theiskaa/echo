#if os(iOS)
  import EchoFront
  import EchoUI
  import UIKit

  extension StageView: UIScrollViewDelegate {
    /// The picture scrolled: the ring follows what shows, the zoom hint follows a pan by hand, and the pane keeps the
    /// middle of what shows, while no zoom moves it and the stage isn't laying out. While fingers drag it, what shows
    /// is the part wanted, asked once they rest or lift; a coast was asked for where it comes to rest as it was let go.
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
      guard zooming.isIdle, !laysOut else {
        return
      }
      placeShown()
      if scroller.isTracking || scroller.isDragging || scroller.isDecelerating {
        hintFollows(scale: 1, offset: scroller.contentOffset, by: .hand)
      }
      guard let layout, let part = shownPart(layout) else {
        return
      }
      pane?.scrolled(to: CGPoint(x: part.midX, y: part.midY))
      if scroller.isDragging, !scroller.isDecelerating {
        pane?.panMoved()
        let speed = scroller.panGestureRecognizer.velocity(in: scroller)
        moves(to: scroller.contentOffset, heading: Self.way(CGVector(dx: -speed.x, dy: -speed.y)))
      }
    }

    /// A pan is let go: the Mac is asked at once for what will show where its coast comes to rest.
    func scrollViewWillEndDragging(
      _ scrollView: UIScrollView,
      withVelocity velocity: CGPoint,
      targetContentOffset: UnsafeMutablePointer<CGPoint>
    ) {
      // Unsafe: the scroll view hands the pointer for this call alone, and it is only read here, within it.
      rests(at: unsafe targetContentOffset.pointee)
    }

    /// A pan ended with no coast, as its finger lifted still or it was cut short: the Mac is asked for what shows.
    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
      if !decelerate {
        rests(at: scroller.contentOffset)
      }
    }

    /// A pan's coast came to rest.
    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
      rests(at: scroller.contentOffset)
    }

    /// A move of the picture the stage made itself, as an edge's reach, came to rest.
    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
      rests(at: scroller.contentOffset)
    }

    /// Trackpad mode's pointer, moved by a finger while the person controls a zoomed picture, moves the view along once
    /// it nears an edge of what shows, by as far as it went past the margin (``PointerPush``), so it never leaves the
    /// screen; at the display's edge the view stops and the pointer goes on.
    ///
    /// - Parameter pointer: Where the pointer is, on the stage.
    /// - Returns: Whether the view follows the pointer this way, rather than gliding.
    func push(toward pointer: CGPoint) -> Bool {
      guard zooming.isIdle, let pane, pane.input.controlling, let layout, !layout.fits else {
        return false
      }
      let push = fills && pane.standsAtPointer ? lead(to: pointer) : pointerPush.push(pointer, in: uncovered)
      guard push != .zero else {
        // Back from the edge, the map no longer lines it; the way it was last pushed is kept for the lift's ask.
        map.pushes(.zero)
        return true
      }
      let now = scroller.contentOffset
      let target = layout.offset(CGPoint(x: now.x + push.dx, y: now.y + push.dy), room: uncovered.size)
      if target != now {
        pointerMovesView()
      }
      scroll(to: target, by: .hand)
      pointerPush.way = Self.way(push)
      map.pushes(pointerPush.way)
      pane.panMoved()
      moves(to: scroller.contentOffset, heading: pointerPush.way)
      return true
    }

    // How far the view goes to stand where the pointer is on the Mac's screen: as far across what the picture has past
    // the glass as the pointer is across the picture.
    private func lead(to pointer: CGPoint) -> CGVector {
      let at = convert(pointer, to: canvas)
      let (picture, room, now) = (canvas.bounds.size, uncovered.size, scroller.contentOffset)
      return CGVector(
        dx: at.x * (1 - room.width / picture.width) - now.x,
        dy: at.y * (1 - room.height / picture.height) - now.y
      )
    }

    /// A first finger landed: Trackpad mode's pointer pushes the view only as it moves on from where it is
    /// (``PointerPush/stands(_:in:)``).
    func pointerStands() {
      guard let input = pane?.input else {
        return
      }
      pointerPush.stands(convert(input.pointerPoint(in: canvas.bounds.size), from: canvas), in: uncovered)
    }

    /// The finger that moved the pointer lifted: the Mac is asked for what shows, the part reaching ahead the way the
    /// view was last pushed.
    func pushEnded() {
      guard pointerPush.way != .zero, let pane, let layout else {
        return
      }
      pane.shows(shownPart(layout), pixels: layout.viewport, zoom: pane.zoomed, heading: pointerPush.way)
      pointerPush.way = .zero
      map.pushes(.zero)
    }

    /// A finger rests during a pan, a drag in the map or the pointer's push, as if lifted: the Mac is asked for what
    /// shows, so a slow read sharpens as it goes.
    func fingerRests() {
      if scroller.isDragging || map.dragging || pointerPush.way != .zero {
        rests(at: scroller.contentOffset)
      }
    }

    /// Scrolls the picture to `offset` as the stage moves it itself, by the pointer's push, a glide or the caret kept
    /// in sight, and the zoom hint follows as `mover` moved it; nothing where it is there already.
    ///
    /// - Parameters:
    ///   - offset: Where the scroll view scrolls to.
    ///   - mover: What moves it.
    func scroll(to offset: CGPoint, by mover: ZoomHint.Mover) {
      guard offset != scroller.contentOffset else {
        return
      }
      scroller.contentOffset = offset
      if zooming.isIdle {
        hintFollows(scale: 1, offset: offset, by: mover)
      }
    }

    /// Which way a move goes, by sign across and down: none for none.
    ///
    /// - Parameter move: The move.
    /// - Returns: Its way.
    static func way(_ move: CGVector) -> CGPoint {
      CGPoint(x: sign(move.dx), y: sign(move.dy))
    }

    // Which way a move goes along one side, by sign: none for none.
    private static func sign(_ move: CGFloat) -> CGFloat {
      move == .zero ? .zero : move < .zero ? -1 : 1
    }

    /// Fingers begin to pan the picture: the view is the person's, the caret isn't followed until they type, and two
    /// fingers that pan it while the person controls the Mac pinch nothing until they lift.
    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
      if pane?.input.controlling == true {
        fingers.gestures.picturePanned()
      }
      stopFollowing()
      pane?.movedByHand(to: nil)
    }

    /// A pan rests at `offset`, or is let go to rest there, or the view is sent there: the Mac is asked for what shows
    /// there.
    ///
    /// - Parameter offset: Where the scroll view rests.
    func rests(at offset: CGPoint) {
      guard zooming.isIdle, let pane, let layout else {
        return
      }
      pane.shows(shownPart(layout, at: offset), pixels: layout.viewport, zoom: pane.zoomed)
    }

    /// The view moved to `offset`, by fingers, a drag in the map, the pointer's push or glide, or the caret followed,
    /// and hasn't come to rest: what shows there is only the part wanted, which the Mac is asked for once the view
    /// rests, or meanwhile only where what shows leaves what is drawn
    /// (``StagePane/moves(_:pixels:zoom:heading:live:)``).
    ///
    /// - Parameters:
    ///   - offset: Where the scroll view is, or goes.
    ///   - heading: Which way the view moves, across and down, by sign.
    ///   - live: What must show in the pictures drawn now, as the caret typed at, as shares of the display.
    func moves(to offset: CGPoint, heading: CGPoint, live: CGRect? = nil) {
      guard zooming.isIdle, let pane, let zoom = pane.zoomed, let layout, let part = shownPart(layout, at: offset)
      else {
        return
      }
      pane.moves(part, pixels: layout.viewport, zoom: zoom, heading: heading, live: live)
    }
  }
#endif
