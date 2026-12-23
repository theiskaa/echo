import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct IntroductionFootTests {
  private static func height(main: IntroductionButton?, quiet: IntroductionButton?) -> Int? {
    let foot = IntroductionFoot(main: main, quiet: quiet, pressMain: {}, pressQuiet: {})
      .frame(width: PreviewStates.phoneWidth)
    return ImageRenderer(content: foot).cgImage?.height
  }

  @Test("the foot is as tall with quiet words or without, and with no main button, so nothing on it ever moves")
  func alwaysAsTall() {
    let frame = PreviewStates.introductionWelcome
    let both = Self.height(main: frame.main, quiet: frame.quiet)
    #expect(both == Int(IntroductionLayout.leastFoot))
    #expect(Self.height(main: frame.main, quiet: nil) == both)
    #expect(Self.height(main: nil, quiet: frame.quiet) == both)
    #expect(Self.height(main: nil, quiet: nil) == both)
  }
}
