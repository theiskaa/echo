import SwiftUI

/// Where All Keys stands, on the row or the rail, handed up to the page, whose list of every key opens from it
/// (``AllKeysPresenting``).
struct AllKeysPlace: PreferenceKey {
  // Computed, as an anchor isn't Sendable and a stored static must be.
  static var defaultValue: Anchor<CGRect>? {
    nil
  }

  static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
    value = value ?? nextValue()
  }
}
