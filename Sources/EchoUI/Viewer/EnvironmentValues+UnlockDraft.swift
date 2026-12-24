import SwiftUI

extension EnvironmentValues {
  /// What is typed in a locked Mac's password field, kept by the page it is on, so a field that page puts somewhere
  /// else, as a phone turns, takes it up; nil where the field keeps its own.
  @Entry var unlockDraft: Binding<String>?
}
