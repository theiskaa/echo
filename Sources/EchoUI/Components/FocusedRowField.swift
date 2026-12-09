import SwiftUI

/// The row field that has the keyboard, or the part of the page kept clear of the keyboard with it
/// (``ClearOfKeyboard``), by its identity in the page that scrolls it, if a field has the keyboard.
struct FocusedRowField: PreferenceKey {
  static let defaultValue: UUID? = nil

  static func reduce(value: inout UUID?, nextValue: () -> UUID?) {
    value = value ?? nextValue()
  }
}
