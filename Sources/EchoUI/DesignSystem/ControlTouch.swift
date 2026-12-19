import SwiftUI

/// Where a header control takes a touch: its own shape, grown by ``ViewerLayout/controlTouchRoom`` where a finger
/// needs more than the control's height.
enum ControlTouch {
  /// A capsule's, such as a segment's or the display menu's.
  static var capsule: some Shape {
    Capsule()
      .inset(by: -ViewerLayout.controlTouchRoom)
  }

  /// A mark narrower than a control is tall, such as the saving mark's, or a button in words shorter than one, such
  /// as the trackpad card's Got It: a control's capsule about its middle, so it takes a touch as a round button does
  /// without moving what stands beside it.
  static var mark: some Shape {
    LeastCapsule(least: ViewerLayout.control)
      .inset(by: -ViewerLayout.controlTouchRoom)
  }

  /// A round button's, such as the stats button's.
  static var circle: some Shape {
    Circle()
      .inset(by: -ViewerLayout.controlTouchRoom)
  }
}
