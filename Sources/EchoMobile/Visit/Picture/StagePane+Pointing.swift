import EchoFront
import EchoUI

/// How fingers point on the visit's Mac.
extension StagePane {
  /// Fingers point as the person, or the room, picked on the visit's Mac.
  ///
  /// - Parameter mode: Touch or Trackpad.
  func pick(_ mode: TouchMode) {
    if input.touchMode != mode {
      input.touchMode = mode
      restand()
    }
  }

  /// How fingers point, once the room is known, watching or controlling, so the room the way to point lays out stands
  /// the same either way: their pick for the Mac, else the way they chose in Settings, else what the room said as it
  /// was first known in the visit that way up.
  func settlePointing() {
    if let mode = way(picked: events.picked()) {
      pick(mode)
    }
  }

  /// How fingers point on the visit's Mac with no pick for it, as Settings gives; nil until the room is known.
  var unpicked: TouchMode? {
    way(picked: nil)
  }

  // How fingers point with this pick for the Mac, once the room is known.
  private func way(picked: TouchMode?) -> TouchMode? {
    guard let room, room.whole.width > 0, room.whole.height > 0 else {
      return nil
    }
    return pointing.mode(room: room, display: shape, picked: picked, preferred: events.preferred())
  }
}
