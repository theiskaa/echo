import SwiftUI

extension EnvironmentValues {
  /// Whose measures an introduction page follows: the system's Echo is built for, but where a preview or a test draws
  /// the other's.
  @Entry var introductionRules = IntroductionRules.here
  /// Where the introduction is and where it was, which says on which side of the page a part stands as it comes or
  /// goes (``IntroductionSlide``); nil outside one.
  @Entry var introductionWay: IntroductionWay?
  /// Whether the introduction stands over what is drawn, which nobody sees then, so nothing there moves by itself.
  @Entry var isUnderIntroduction = false
}
