import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct IntroductionFootTests {
  private static func height(
    main: IntroductionButton?,
    quiet: IntroductionButton?,
    text: DynamicTypeSize = .large
  ) -> Int? {
    let foot = IntroductionFoot(main: main, quiet: quiet, pressMain: {}, pressQuiet: {})
      .frame(width: PreviewStates.phoneWidth)
      .dynamicTypeSize(text)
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

  #if os(iOS)
    @Test("in the largest text, where the quiet words take more than their room, they still don't move the main button")
    func largestText() throws {
      let frame = PreviewStates.introductionWelcome
      let both = try #require(Self.height(main: frame.main, quiet: frame.quiet, text: .accessibility5))
      #expect(both > Int(IntroductionLayout.leastFoot))
      #expect(Self.height(main: frame.main, quiet: nil, text: .accessibility5) == both)
    }
  #endif
}
