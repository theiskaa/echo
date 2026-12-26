import SwiftUI

/// Where a finger on the arrows' joystick is from the stick's middle, which starts where the finger landed and trails
/// it once it goes past the rim. Measured from the landing for the whole touch, a finger 60 pt out had to come back
/// 54 pt to let its arrow go, and go 66 pt up to turn it; from a middle that trails it is as near at any length. Pure.
struct JoystickPull: Equatable {
  /// How far the finger gets from the middle before the middle follows: the rim, and 2 pt more so that rounding never
  /// takes a finger past it back inside.
  static let reach = KeyRowLayout.stickReach + 2

  // The middle, from where the finger landed.
  private var middle = CGSize.zero

  /// The finger moved.
  ///
  /// - Parameter translation: How far it is from where it landed.
  /// - Returns: How far it is from the middle.
  mutating func pull(_ translation: CGSize) -> CGSize {
    let from = CGSize(width: translation.width - middle.width, height: translation.height - middle.height)
    let distance = hypot(from.width, from.height)
    guard distance > Self.reach else {
      return from
    }
    let share = Self.reach / distance
    let held = CGSize(width: from.width * share, height: from.height * share)
    middle = CGSize(width: translation.width - held.width, height: translation.height - held.height)
    return held
  }
}
