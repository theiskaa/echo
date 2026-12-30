import EchoUI
import Testing

@testable import EchoMobile

struct FullScreenTests {
  @Test("what the sides brought goes as the Mac is touched, but not where they stand for good, as with VoiceOver")
  func clears() {
    var screen = FullScreen()
    screen.enter(teaches: false)
    #expect(screen.out.isEmpty)
    screen.slid(.leading, isOut: true)
    screen.clear()
    #expect(screen.out.isEmpty)
    screen.stands(true)
    screen.clear()
    #expect(screen.out == [.leading, .trailing])
    screen.slid(.leading, isOut: false)
    #expect(screen.out == [.trailing])
  }

  @Test("the keyboard coming up or going puts the sides away, and leaving forgets it")
  func typing() {
    var screen = FullScreen()
    screen.enter(teaches: false)
    screen.slid(.trailing, isOut: true)
    screen.types(true)
    #expect(screen.typing && screen.out.isEmpty)
    screen.leave()
    screen.enter(teaches: false)
    #expect(!screen.typing)
  }
}
