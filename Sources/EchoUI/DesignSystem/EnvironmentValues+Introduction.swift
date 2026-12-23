import SwiftUI

extension EnvironmentValues {
  /// Whose measures an introduction page follows: the system's Echo is built for, but where a preview or a test draws
  /// the other's.
  @Entry var introductionRules = IntroductionRules.here
  /// Whether the introduction is going on to a later page rather than back, which says from which side a page's parts
  /// come and to which they go (``IntroductionSlide``).
  @Entry var introductionForward = true
}
