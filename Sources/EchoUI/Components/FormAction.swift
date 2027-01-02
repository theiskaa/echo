import SwiftUI

/// Words in a group that do something, such as a title's Look Again or a note's Open Settings: what they say, and
/// what they do.
struct FormAction {
  let title: String
  /// What VoiceOver calls it, where the words alone don't say what they act on.
  var spoken: String?
  var isEnabled = true
  /// Where VoiceOver stands on it, for a page that moves it there; nil where none does.
  var isRead: AccessibilityFocusState<Bool>.Binding?
  let perform: () -> Void
}
