import EchoFront
import EchoUI

/// What the stage says over the picture or on the pad, and for how long: the control note, the gesture tip in
/// its place, the line about how the scene last left, and the tip about the keys.
extension StagePane {
  /// The tip about the Mac trackpad's gestures shows, in the control note's place and for as long: after the control
  /// note while that shows, at once otherwise, and only while the person controls the Mac.
  ///
  /// - Parameter shown: Told once the tip shows; never if control stops or the visit ends first.
  func showGestureTip(then shown: @escaping () -> Void) {
    tipPlayed = shown
    if lines.noteShown {
      tipWaits = true
    } else {
      playGestureTip(after: .zero)
    }
  }

  /// Plays the line about how the scene left at the picture's foot. Once it has played it is let go, so the line
  /// there, should it play again in this visit, is the control shortcut's.
  func play(_ line: SwitchHint) {
    lines.switchLine = line
    lines.plays += 1
    lineTimer?.cancel()
    // The line is let go once it has played; a new line or the visit ending cancels the wait.
    lineTimer = after(Motion.hintLength) { $0.lines.switchLine = nil }
  }

  /// The control hint plays again at the picture's foot, as a touch, a click or a key while watching asks.
  func replayHint() {
    lines.plays += 1
  }

  /// Shows a tip about the keys, for as long as it takes to read.
  ///
  /// - Parameter tip: The tip.
  func showRowTip(_ tip: KeyRowTip) {
    rowTip = tip
    rowTipTimer?.cancel()
    // The tip goes once it has been read; showing it again, its button or the visit ending cancel the wait.
    rowTipTimer = after(Motion.tipLength) { $0.rowTip = nil }
  }

  /// The tip about the keys waits out of sight, so its time to be read stops, or shows again and has all of it.
  ///
  /// - Parameter waits: Whether it waits.
  func rowTip(waits: Bool) {
    guard let rowTip else {
      return
    }
    if waits {
      rowTipTimer?.cancel()
    } else {
      showRowTip(rowTip)
    }
  }

  /// The tip about the keys goes, as its button took the person to Settings, they talk to type or the visit ended.
  func hideRowTip() {
    rowTipTimer?.cancel()
    rowTipTimer = nil
    rowTip = nil
  }

  /// The control note shows for as long as it takes to read, with what the presenter has for it to say: why Echo took
  /// control, or that the lesson is only practice.
  func showNote() {
    lines.noteShown = true
    noteTimer?.cancel()
    // The note holds a moment, then fades; control stopping or the visit ending cancels it.
    noteTimer = after(Motion.noteHold) { $0.hideNote() }
  }

  func hideNote() {
    noteTimer?.cancel()
    noteTimer = nil
    if lines.noteShown {
      lines.noteShown = false
    }
    if tipWaits {
      tipWaits = false
      playGestureTip(after: Motion.noteGap)
    }
  }

  // The tip shows for as long as the control note does, once the note has faded, while the person controls the Mac.
  private func playGestureTip(after gap: Duration) {
    gestureTipTimer?.cancel()
    // The tip waits for the note to fade, holds, then goes; control stopping or the visit ending cancels it.
    gestureTipTimer = after(gap) { pane in
      guard pane.input.controlling else {
        return
      }
      pane.lines.gestureTip = true
      pane.tipPlayed?()
      pane.tipPlayed = nil
      pane.gestureTipTimer = pane.after(Motion.noteHold) { $0.lines.gestureTip = false }
    }
  }

  func hideGestureTip() {
    gestureTipTimer?.cancel()
    gestureTipTimer = nil
    tipPlayed = nil
    if lines.gestureTip {
      lines.gestureTip = false
    }
  }
}
