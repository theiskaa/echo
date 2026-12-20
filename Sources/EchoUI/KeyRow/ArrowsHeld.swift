import SwiftUI

/// Whether a finger holds the keys row's arrows' joystick, handed up to the row, which dims its other keys meanwhile.
struct ArrowsHeld: PreferenceKey {
  static var defaultValue: Bool {
    false
  }

  static func reduce(value: inout Bool, nextValue: () -> Bool) {
    value = value || nextValue()
  }
}
