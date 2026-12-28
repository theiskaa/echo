import SwiftUI

/// Moves what a switch between watching and controlling changes, `value`, in the transaction the switch is published
/// in (``Motion/modeSwitch``), so the card, the bar's words, the mode's button and the ring go and turn back as one;
/// where the change comes in no animation, as on the Mac, on the mode's own spring; with Reduce Motion as a fade. A
/// change held still, as a first picture that comes controlled, stays still.
struct ModeSwitchMotion<Value: Equatable>: ViewModifier {
  /// What the switch changes.
  let value: Value
  /// Whether the person asked for less motion, where the environment doesn't reach, as in a toolbar; nil to read it.
  var reduces: Bool?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    let fades = reduces ?? reduceMotion
    return
      content
      .transaction(value: value) { change in
        if change.disablesAnimations {
          change.animation = nil
        } else if fades {
          change.animation = Motion.reduced
        } else if change.animation == nil {
          change.animation = Motion.modeChange
        }
      }
  }
}
