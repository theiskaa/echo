import CoreGraphics
import EchoFront
import EchoUI
import EchoWire

/// A window of the Mac's that the picture goes to, as the person chose it on the card.
extension StagePane {
  // How long the Mac has to say where the window stands once opened, before the picture goes to where it was listed.
  // Not measured: longer than a round trip, and short enough not to look like nothing happened.
  static let windowWait = Duration.milliseconds(500)
  // How long for one parked out of sight, which the Mac waits for up to a second to come back, before it is given up.
  // Not measured.
  static let returnWait = Duration.milliseconds(1500)

  /// The window the person chose, while the picture goes to it or stands at it.
  var chosenWindow: StageWindow? {
    windowAim.window
  }

  /// The person chose a window, which the Mac is asked to open: the picture zooms for it to fill its room once the Mac
  /// says where it stands (``windowPlaced(_:)``), or after ``windowWait`` where it was listed, and once its display
  /// shows, in place of the zoom kept for that. One parked out of sight is given up after ``returnWait``.
  ///
  /// - Parameters:
  ///   - id: Its id on the Mac.
  ///   - place: Its place on its display as the Mac listed it, as shares of it.
  ///   - display: The display.
  func show(window id: UInt32, listed place: CGRect, on display: UInt32) {
    // Neither a move of the view nor a click before it says anything of where the person types there.
    caretFollow.windowChosen()
    input.clickAim.windowOpened()
    windowAim.choose(id, listed: place, on: display)
    windowTimer?.cancel()
    windowTimer = after(chosenWindow?.isInSight == true ? Self.windowWait : Self.returnWait) { pane in
      if pane.chosenWindow?.isInSight == true {
        pane.goToWindow()
      } else {
        pane.leaveWindow()
      }
    }
  }

  /// The person chose a window that the picture goes to none of the way for: it stays as it is, also as focus
  /// comes with the window.
  func staysForWindow() {
    leaveWindow()
    input.clickAim.windowOpened()
  }

  /// The Mac says where a window it opened stands now: the picture goes there, also where it went to the listed place
  /// already, unless the person moved it since or chose another; to none where it moved to another display meanwhile,
  /// or the Mac didn't open it. A place out of sight says nothing: the Mac is still to bring the window back.
  ///
  /// - Parameter word: The window and where it stands; nil where what was chosen didn't open.
  func windowPlaced(_ word: WindowPlaced?) {
    guard word.map({ WindowZoom.isInSight($0.place.shares) }) ?? true else {
      return
    }
    switch windowAim.placed(word) {
    case .goes: goToWindow()
    case .leaves: leaveWindow()
    case .stays: break
    }
  }

  /// The picture goes to no window any more, and stays as it is.
  func leaveWindow() {
    windowTimer?.cancel()
    windowAim.leave()
  }

  /// The picture's room changed, but for Echo's keyboard and the strip over it: the window the picture stands at fills
  /// it again, at once, as the stage lays out for the room and what moves that moves the picture.
  func windowRoomChanged() {
    guard let window = chosenWindow, window.isReached, !window.isPanned else {
      return
    }
    let zoom = zoom(onto: window.place)
    let middle = zoom == .fit ? nil : window.middle
    typingZoom.wentToWindow(zoom, middle: middle, typing: keyboardUp)
    take(zoom, middle: middle)
  }

  /// Where a window is on the glass now.
  ///
  /// - Parameters:
  ///   - window: Its place on its display, as shares of it.
  ///   - display: The display.
  /// - Returns: Where, in the app window's points; nil where its display doesn't show, or it is out of sight there.
  func onGlass(window: CGRect, on display: UInt32) -> CGRect? {
    display == zoomDisplay && WindowZoom.isInSight(window) ? stage.onGlass(window) : nil
  }

  /// Where a window will be on the glass once the picture went to it, for its tile to go there with it.
  ///
  /// - Parameters:
  ///   - window: Its place on its display now, as shares of it.
  ///   - display: The display.
  /// - Returns: Where, in the app window's points; nil where its display doesn't show, or it is out of sight there.
  func willBeOnGlass(window: CGRect, on display: UInt32) -> CGRect? {
    guard display == zoomDisplay, WindowZoom.isInSight(window), let points, let fit else {
      return nil
    }
    let zoom = zoom(onto: window)
    let scale = zoom.value(fit: fit)
    guard let stands = stands(at: zoom) else {
      return nil
    }
    let picture = CGSize(width: points.width * scale, height: points.height * scale)
    let place = WindowZoom.lands(window, picture: picture, shown: stands.shown)
    return stage.roomOnGlass(place.offsetBy(dx: stands.frame.minX, dy: stands.frame.minY))
  }

  /// The zoom a display that comes on opens at: that of the window it was switched to for, or Fit until that is
  /// back in sight, else the one kept for it.
  ///
  /// - Parameter display: The display, whose points and shape the pane has taken.
  /// - Returns: The zoom; nil for Fit.
  func opening(_ display: UInt32) -> KeptZoom? {
    switch windowAim.opens(display) {
    case .kept:
      windowTimer?.cancel()
      return events.keptZoom(display)
    case .fit:
      return nil
    case .window(let window):
      windowTimer?.cancel()
      movePointer(to: window.middle)
      guard case .zoomed(let zoom) = zoom(onto: window.place) else {
        return nil
      }
      return KeptZoom(zoom: zoom, middle: window.middle)
    }
  }

  /// Whether the picture is about to go to the window the person chose, on the display that shows: Echo's keyboard,
  /// coming first, leaves the zoom to that.
  var goesToWindow: Bool {
    chosenWindow.map { !$0.isReached && $0.display == zoomDisplay } ?? false
  }

  /// The window the person chose, while the picture stands zoomed at it and what they work at, where it is known, is in
  /// it: its zoom then stays as Echo's keyboard comes.
  var windowTypedIn: StageWindow? {
    guard let window = chosenWindow, window.isReached, zoom != .fit,
      aimedCaret.map({ window.place.contains(CGPoint(x: $0.midX, y: $0.midY)) }) ?? true
    else {
      return nil
    }
    return window
  }

  // The picture zooms for the window to fill it where its display shows, else as that comes on (``opening(_:)``). In
  // Trackpad mode the pointer goes to the window's middle first, as the picture follows the pointer past Fit. Where
  // fingers hold the zoom it is theirs.
  private func goToWindow() {
    windowTimer?.cancel()
    guard let window = chosenWindow, window.display == zoomDisplay else {
      return
    }
    guard !window.isPanned else {
      leaveWindow()
      return
    }
    if !window.isReached {
      movePointer(to: window.middle)
      keep()
    }
    let zoom = zoom(onto: window.place)
    let middle = zoom == .fit ? nil : window.middle
    let answer = stage.zoom(zoom, middle, .window)
    guard answer != .held else {
      leaveWindow()
      return
    }
    windowAim.reached()
    typingZoom.wentToWindow(zoom, middle: middle, typing: keyboardUp)
    answered(answer, zoom, middle: middle)
  }

  // Trackpad mode's pointer, drawn there at once. The Mac hears it now, or before the next gesture where its display
  // isn't on yet.
  private func movePointer(to middle: CGPoint) {
    if input.controlling, input.touchMode == .trackpad {
      input.pointerGlided(to: middle, in: Self.unit)
    }
  }

  // The zoom for a window: the least there is where all of the display reads well, as on an iPad, whose picture only
  // moves to have the window in it.
  private func zoom(onto window: CGRect) -> PictureZoom {
    guard let points, let fit, !WindowZoom.reads(points, room: windowRoom) else {
      return allowed(.fit)
    }
    return allowed(WindowZoom.onto(window, of: points, fit: fit, room: windowRoom))
  }

  // What of the picture shows at a zoom past Fit with Echo's keyboard down: it comes and goes with each field, and a
  // window follows none of that.
  private func windowRoom(at zoom: CGFloat) -> CGSize? {
    stands(at: .zoomed(zoom), in: room?.uncovered)?.shown
  }
}
