import EchoUI
import Testing

@testable import EchoMobile

struct FullScreenTests {
  @Test("both sides stand as it begins, and go by themselves however the person has them go")
  func greets() {
    var screen = FullScreen()
    screen.enter(teaches: false)
    #expect(screen.out == [.leading, .trailing] && screen.greets)
    screen.clear()
    #expect(screen.out.isEmpty && !screen.greets)
    screen.slid(.leading, isOut: true)
    #expect(!screen.greets)
  }

  @Test("what the sides brought goes as the Mac is touched, but not where they stand for good, as with VoiceOver")
  func clears() {
    var screen = FullScreen()
    screen.enter(teaches: false)
    screen.clear()
    screen.slid(.leading, isOut: true)
    screen.clear()
    #expect(screen.out.isEmpty)
    screen.stands(true)
    screen.clear()
    #expect(screen.out == [.leading, .trailing])
    screen.slid(.leading, isOut: false)
    #expect(screen.out == [.trailing])
  }

  @Test("the sides greet again once they no longer stay for good, turned off while the picture was on its page")
  func staysForgotten() {
    var screen = FullScreen()
    screen.enter(teaches: false)
    screen.stands(true)
    screen.leave()
    screen.enter(teaches: false)
    screen.stands(false)
    #expect(screen.greets && screen.out == [.leading, .trailing])
  }

  @Test("the note that says how it works stays as a side is slid or makes way, until the person read it")
  func teaches() {
    var screen = FullScreen()
    screen.enter(teaches: true)
    #expect(screen.teaches && !screen.greets)
    screen.slid(.leading, isOut: false)
    screen.clear()
    #expect(screen.teaches)
    screen.understood()
    #expect(!screen.teaches && !screen.greets && screen.out.isEmpty)
  }

  @Test("a tap at a Mac only watched brings the sides, the next takes them away, and the one after brings them again")
  func tapsWatched() {
    var screen = FullScreen()
    screen.enter(teaches: false)
    screen.clear()
    for isOut in [true, false, true] {
      screen.touched()
      screen.brings([.leading, .trailing])
      #expect(screen.out.isEmpty != isOut)
    }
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
