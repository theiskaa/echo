import CoreGraphics
import EchoFront

/// A window of the Mac's that the picture goes to, as the person chose it on the card.
extension StagePane {
  /// The picture zooms for a window to fill it, at once where its display shows, else as that display comes on, in
  /// place of the zoom kept for it. In Trackpad mode the pointer goes to the window's middle first, as the picture
  /// follows the pointer past Fit.
  ///
  /// - Parameters:
  ///   - window: The window's place on its display, as shares of it.
  ///   - display: The display.
  func show(window: CGRect, on display: UInt32) {
    guard display == zoomDisplay else {
      windowWaits = (display, window)
      return
    }
    windowWaits = nil
    let zoom = allowed(zoom(onto: window))
    let middle = CGPoint(x: window.midX, y: window.midY)
    movePointer(to: middle)
    answered(stage.zoom(zoom, zoom == .fit ? nil : middle, .hand), zoom, middle: zoom == .fit ? nil : middle)
  }

  /// Where a window is on the glass now.
  ///
  /// - Parameters:
  ///   - window: Its place on its display, as shares of it.
  ///   - display: The display.
  /// - Returns: Where, in the app window's points; nil where its display doesn't show.
  func onGlass(window: CGRect, on display: UInt32) -> CGRect? {
    display == zoomDisplay ? stage.onGlass(window) : nil
  }

  /// The zoom a display that comes on opens at: that of the window it was switched to for, else the one kept for it.
  ///
  /// - Parameter display: The display, whose points and shape the pane has taken.
  /// - Returns: The zoom; nil for Fit.
  func opening(_ display: UInt32) -> KeptZoom? {
    let waits = windowWaits
    windowWaits = nil
    guard let waits, waits.display == display else {
      return events.keptZoom(display)
    }
    guard case .zoomed(let zoom) = zoom(onto: waits.window) else {
      return nil
    }
    let middle = CGPoint(x: waits.window.midX, y: waits.window.midY)
    movePointer(to: middle)
    return KeptZoom(zoom: zoom, middle: middle)
  }

  // Trackpad mode's pointer, drawn there at once. The Mac hears it now, or before the next gesture where its display
  // isn't on yet.
  private func movePointer(to middle: CGPoint) {
    if input.controlling, input.touchMode == .trackpad {
      input.pointerGlided(to: middle, in: Self.unit)
    }
  }

  private func zoom(onto window: CGRect) -> PictureZoom {
    guard let points, let fit else {
      return .fit
    }
    return WindowZoom.onto(window, of: points, fit: fit) { stands(at: .zoomed($0))?.shown }
  }
}
