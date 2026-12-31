import Testing

@testable import EchoMobile

struct FullScreenTests {
  @Test("both sides stand as it begins, and go by themselves however the person has them go")
  func greets() {
    var screen = FullScreen()
    screen.enter(teaches: false)
    #expect(screen.isOut && screen.greets)
    screen.clear()
    #expect(!screen.isOut && !screen.greets)
    screen.slid(isOut: true)
    #expect(!screen.greets)
  }

  @Test("what the sides brought goes as the Mac is touched, but not where they stand for good, as with VoiceOver")
  func clears() {
    var screen = FullScreen()
    screen.enter(teaches: false)
    screen.clear()
    screen.slid(isOut: true)
    screen.clear()
    #expect(!screen.isOut)
    screen.stands(true)
    screen.clear()
    #expect(screen.isOut)
    screen.slid(isOut: false)
    #expect(!screen.isOut)
  }

  @Test("the sides greet again once they no longer stay for good, turned off while the picture was on its page")
  func staysForgotten() {
    var screen = FullScreen()
    screen.enter(teaches: false)
    screen.stands(true)
    screen.leave()
    screen.enter(teaches: false)
    screen.stands(false)
    #expect(screen.greets && screen.isOut)
  }

  @Test("both sides stand beside the note that says how it works, whatever is touched, until the person read it")
  func teaches() {
    var screen = FullScreen()
    screen.enter(teaches: true)
    #expect(screen.teaches && !screen.greets)
    screen.touched()
    screen.clear()
    #expect(screen.teaches && screen.isOut)
    screen.understood()
    #expect(!screen.teaches && !screen.greets && !screen.isOut)
  }

  @Test("a tap at a Mac only watched brings the sides, the next takes them away, and the one after brings them again")
  func tapsWatched() {
    var screen = FullScreen()
    screen.enter(teaches: false)
    screen.clear()
    for isOut in [true, false, true] {
      screen.touched()
      screen.comes()
      #expect(screen.isOut == isOut)
    }
  }

  @Test("a touch of the Mac takes the sides away as the person has it, or as it just began, and the next is told too")
  func answersTouch() {
    for goes in FullScreenGoes.allCases {
      var screen = FullScreen()
      screen.enter(teaches: false)
      #expect(screen.answersTouch(where: goes))
      screen.clear()
      #expect(!screen.answersTouch(where: goes))
      screen.slid(isOut: true)
      #expect(screen.answersTouch(where: goes) == (goes == .touch))
      screen.touched()
      #expect(screen.answersTouch(where: goes))
      screen.touched()
      #expect(!screen.answersTouch(where: goes))
    }
  }

  @Test("the keyboard coming up or going puts the sides away, and leaving forgets it")
  func typing() {
    var screen = FullScreen()
    screen.enter(teaches: false)
    screen.slid(isOut: true)
    screen.types(true)
    #expect(screen.typing && !screen.isOut)
    screen.leave()
    screen.enter(teaches: false)
    #expect(!screen.typing)
  }
}
