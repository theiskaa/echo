import CoreGraphics
import EchoFront
import EchoUI
import EchoWire

/// What the pane tells the Mac of the stage's size: once per size, and nothing while the keys row comes or goes,
/// the device turns, a hinge folds, the person resizes the window or the scene is away.
extension StagePane {
  /// The picture is asked for again, at the same size.
  func askForPicture() {
    report.ask()
    tell(next())
  }

  /// The stage laid out, at the size it asks the Mac for: a new shape waiting for it is told now. A turn of the window
  /// it is in, from taller than wide to wider than tall or back, holds the viewport, and each size the stage is laid
  /// out at meanwhile waits afresh, so a turn tells the Mac one size once the stage has stayed at it for
  /// ``Motion/roomSettle``, whatever order the room's change and the stage's layout come in. A window the person
  /// resizes by hand past square is no turn: its size is told as the resizing ends. On a device with a hinge a window
  /// that changes size is held the same way, as a fold lays it out for another display (``FoldHold``).
  ///
  /// - Parameters:
  ///   - pixels: The size in pixels the Mac is asked for all of its display.
  ///   - window: The size of the window the stage is in, in points.
  ///   - shown: What of the display shows, as shares of it; nil at Fit. The Mac is asked for that part as
  ///     ``RegionAsk`` says.
  ///   - fit: The pixels all of the display takes at Fit; `pixels` for nil.
  func resize(_ pixels: CGSize, window: CGSize, shown: CGRect? = nil, fit: CGSize? = nil) {
    let resized = pixels != self.pixels
    self.pixels = pixels
    fitPixels = fit ?? pixels
    ask.ask(shown: shown, zoom: zoomed ?? .zero, picture: pixels)
    let turning = Self.turned(from: self.window, to: window) || (turnTimer != nil && resized)
    if turning, !report.holds(.resizing) {
      turn()
    }
    // The first window the stage is laid out in is no change, and one the person resizes by hand is theirs.
    let moved = self.window != .zero && window != self.window && !report.holds(.resizing)
    if resized || moved {
      let now = elapsed()
      foldHold.laidOut(window: moved, at: now)
      holdForFold(at: now)
    }
    self.window = window
    let viewport = next()
    tell(reshaping ? endReshaping() : viewport)
  }

  /// The device's hinge, as the stage reads it while a visit is under way: a fold that changes holds the viewport
  /// until the fold has stayed as it is, and the stage's size too if it changed meanwhile (``FoldHold``), then tells
  /// the size it ended at, only if it changed.
  ///
  /// - Parameter fold: How the hinge is folded; nil once it is no longer followed.
  func folded(_ fold: FoldHold.Fold?) {
    let now = elapsed()
    foldHold.hinge(fold, at: now)
    holdForFold(at: now)
  }

  /// Whether the person is resizing the window by hand: nothing is told meanwhile, and the size it ends at once done.
  ///
  /// - Parameter resizing: Whether they are.
  func resizing(_ resizing: Bool) {
    if resizing {
      report.hold(.resizing)
    } else {
      tell(release(.resizing))
    }
  }

  /// The scene went to the background, or came back from it. Away, nothing is told as the system lays the scene out
  /// at other sizes for it; back, the size the stage ends at is told, if it changed. A resizing by hand the scene left
  /// in the middle of is over by then, though the end of it may never have been said.
  ///
  /// - Parameter away: Whether the scene is away.
  func away(_ away: Bool) {
    if away {
      report.hold(.background)
    } else {
      report.release(.resizing)
      tell(release(.background))
    }
  }

  // The keys row came or went: the viewport is held, and let go once the room has stayed as it is. A wait under way
  // starts over, so only the room the row ends in is told.
  func settle() {
    report.hold(.settling)
    settleTimer?.cancel()
    settleTimer = after(Motion.roomSettle) { pane in
      pane.tell(pane.endSettling())
    }
  }

  // Whether a window turned: from taller than wide to wider than tall, or back. A square or empty one is neither.
  private static func turned(from old: CGSize, to new: CGSize) -> Bool {
    (old.height > old.width && new.width > new.height) || (old.width > old.height && new.height > new.width)
  }

  // The device turned, or the stage was laid out at a new size as it turns: the viewport is held, and let go once the
  // stage has stayed at one size. A wait under way starts over.
  private func turn() {
    report.hold(.turning)
    turnTimer?.cancel()
    turnTimer = after(Motion.roomSettle) { pane in
      pane.turnTimer = nil
      pane.tell(pane.release(.turning))
    }
  }

  // Holds the viewport for a fold while its hold has time left, with one wait for its end.
  private func holdForFold(at now: Duration) {
    if foldTimer == nil, let left = foldHold.left(at: now) {
      report.hold(.folding)
      waitForFold(left)
    }
  }

  // Waits `wait` for a fold's hold to end, which a later fold or a new size may have moved on meanwhile: it waits on
  // for what is left of it then, and lets the viewport go once nothing is. The clock is read once for both, so no
  // hold is left with nothing waiting to end it.
  private func waitForFold(_ wait: Duration) {
    foldTimer = after(wait) { pane in
      if let left = pane.foldHold.left(at: pane.elapsed()) {
        pane.waitForFold(left)
      } else {
        pane.foldTimer = nil
        pane.tell(pane.release(.folding))
      }
    }
  }

  // The room has stayed as it is, or the visit it was for ended.
  func endSettling() -> Viewport? {
    guard let settleTimer else {
      return nil
    }
    settleTimer.cancel()
    self.settleTimer = nil
    return release(.settling)
  }

  // The stage is laid out at the new shape, or the visit it was for ended.
  func endReshaping() -> Viewport? {
    guard reshaping else {
      return nil
    }
    reshaping = false
    return release(.fitting)
  }

  // Lets go of `reason`: the viewport to tell once nothing holds it, if it changed or the picture was asked for.
  func release(_ reason: ViewportHold) -> Viewport? {
    report.release(reason)
    return next()
  }

  // What is asked of the Mac on the display shown, unless told already or held.
  func next() -> Viewport? {
    guard let display else {
      return nil
    }
    let pixels = ask.pixels
    let wanted = Viewport(
      display: display,
      width: UInt32(pixels.width),
      height: UInt32(pixels.height),
      region: ask.region
    )
    return report.next(wholeFirst.viewport(wanted, fit: fitPixels))
  }

  // Tells the visit a viewport, when there is one to tell, with a line in the log for each: every size told may start
  // the Mac's picture afresh, so a run on a device counts them.
  func tell(_ viewport: Viewport?) {
    guard let viewport else {
      return
    }
    let part = viewport.region.map { " of a part \($0.width) × \($0.height) wide" } ?? ""
    Log.stage.notice(
      "Told the Mac a viewport: \(viewport.width) × \(viewport.height) on display \(viewport.display)\(part, privacy: .public)"
    )
    askTime.asked(at: elapsed())
    events.resized(viewport)
  }
}
