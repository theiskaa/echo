#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  struct IntroductionFadingTests {
    private typealias Drawing = @Sendable (IntroductionFading.Content, TransitionPhase) -> IntroductionFading.Body

    // The fade's body as SwiftUI calls it, on the thread it draws on, though its type says the main actor.
    @MainActor private static func drawing() -> Drawing {
      let body: @MainActor (IntroductionFading.Content, TransitionPhase) -> IntroductionFading.Body =
        IntroductionFading(comes: .default, goes: .default).body
      return unsafeBitCast(body, to: Drawing.self)
    }

    // Whether it was drawn off the main thread. What fades is SwiftUI's empty stand-in, which only SwiftUI can make.
    private static func isDrawnOff(by drawing: Drawing) -> Bool {
      _ = drawing(unsafeBitCast((), to: IntroductionFading.Content.self), .identity)
      return !Thread.isMainThread
    }

    @Test("a fade that SwiftUI draws off the main thread doesn't stop the app")
    func drawsOffTheMainThread() async {
      await #expect(processExitsWith: .success) {
        let drawing = await Self.drawing()
        let isOff = await Task.detached { Self.isDrawnOff(by: drawing) }.value
        try #require(isOff)
      }
    }
  }
#endif
