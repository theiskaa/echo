/// What the speaker does as the device's sound output changes under it. The device it played on going away, as wired
/// headphones taken out or AirPods leaving, ends it, which mutes, so the room never hears what was meant for the
/// headphones. So does the output moving off headphones or AirPods while they are still there, as AirPods taken out of
/// the ears or put in their case do, the device playing on its speakers in their place. A new device, as headphones put
/// in or AirPods joining, or the same one changing its format, carries the sound on, there: started again at most once
/// a second, as a device that keeps changing ends it instead. Pure.
enum OutputChange: Equatable {
  /// The speaker ends, and the sound mutes.
  case end
  /// The speaker starts again on the output there is now, with the sound waiting to play.
  case restart

  /// The least time between two starts again.
  static let restartGap = Duration.seconds(1)

  /// What the speaker does after its output changed.
  ///
  /// - Parameters:
  ///   - deviceGone: Whether the device it played on went away.
  ///   - leftPersonal: Whether the output moved off the device it played on to the person alone.
  ///   - restarted: When it last started again, from any fixed moment; nil if it never has.
  ///   - now: The time now, from the same moment.
  /// - Returns: What it does.
  static func after(deviceGone: Bool, leftPersonal: Bool, restarted: Duration?, now: Duration) -> OutputChange {
    guard !deviceGone, !leftPersonal else {
      return .end
    }
    if let restarted, now - restarted < restartGap {
      return .end
    }
    return .restart
  }
}
