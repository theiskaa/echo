import SwiftUI

/// What the keys row's pressed keys show above them (``KeyRowPopup``), handed up to the row.
struct KeyRowPopups: PreferenceKey {
  static var defaultValue: [KeyRowPopup] {
    []
  }

  static func reduce(value: inout [KeyRowPopup], nextValue: () -> [KeyRowPopup]) {
    value += nextValue()
  }
}
