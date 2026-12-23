import Testing

@testable import EchoMobile

struct HeldTextTests {
  @Test("a pause holds nothing in the strip: what is typed over it goes, in order, as the picture is back")
  func pausedGoesOnResume() {
    var hold = HeldText()
    hold.pause(at: .seconds(10))
    #expect(!hold.holds)
    hold.typed([.typed("l")], at: .seconds(11))
    hold.typed([.typed("s")], at: .seconds(11))
    #expect(hold.ahead.text == "ls")
    #expect(hold.resume(at: .seconds(12)) == [.fix(deletes: 0, text: "ls")])
    #expect(hold.ahead.isEmpty)
    #expect(hold.attempts.isEmpty)
  }

  @Test("what goes as the picture is back may be lost in a pause right after, and is kept apart as any other")
  func pausedAgain() {
    var hold = HeldText()
    hold.pause(at: .seconds(10))
    hold.typed([.typed("l"), .typed("s"), .typed("\n")], at: .seconds(11))
    _ = hold.resume(at: .seconds(12))
    hold.pause(at: .seconds(13))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(14))
    #expect(hold.attempts == [.init(text: "ls", returned: true)])
  }

  @Test("what went just before a pause still arrives as the picture is back, and is kept nowhere")
  func sentBeforePauseArrives() {
    var hold = HeldText()
    hold.sent("make", returned: true, at: .milliseconds(9500))
    hold.typed([.typed("x")], at: .milliseconds(9500))
    hold.pause(at: .seconds(10))
    #expect(hold.resume(at: .seconds(12)).isEmpty)
    #expect(hold.attempts.isEmpty)
  }

  @Test("with a Mac that drops what came late, typing over a pause goes only where nothing went just before it")
  func lateIsLost() {
    let before: [(Duration, went: [TypingBuffer.Sent], kept: [HeldText.Attempt])] = [
      (.seconds(8), [.fix(deletes: 0, text: "s")], []),
      (.milliseconds(9500), [], [.init(text: "ls", returned: false)]),
    ]
    for (time, went, kept) in before {
      var hold = HeldText()
      hold.typed([.typed("l")], at: time)
      hold.pause(at: .seconds(10))
      hold.typed([.typed("s")], at: .seconds(11))
      hold.lateIsLost()
      #expect(hold.resume(at: .seconds(12)) == went)
      #expect(hold.attempts == kept)
    }
  }

  @Test("as the person leaves Echo all that went is first seen to the Mac: none is kept apart, nor what is typed next")
  func leaving() {
    var hold = HeldText()
    hold.sent("make", returned: true, at: .milliseconds(9500))
    hold.typed([.typed("l")], at: .milliseconds(9500))
    hold.mayMove(at: .milliseconds(9500))
    hold.pause(at: .seconds(10), leaving: true)
    hold.typed([.typed("s")], at: .seconds(11))
    var moved = hold
    #expect(hold.resume(at: .seconds(12)) == [.fix(deletes: 0, text: "s")])
    moved.aheadMoves()
    _ = moved.resume(at: .seconds(12))
    #expect(moved.attempts == [.init(text: "s", returned: false)])
  }

  @Test("a line brought back ends what was said of a word composed before it, so what is typed next joins the line")
  func broughtBackEndsWord() {
    var hold = HeldText()
    hold.putAside("ls")
    hold.wordMoved = true
    #expect(hold.bring(0)?.text == "ls")
    #expect(!hold.wordMoved)
  }

  @Test("each line typed is kept apart as its own, with the Return after it asked for, and a blank one isn't")
  func linesKeptApart() {
    var hold = HeldText()
    hold.pause(at: .seconds(10))
    hold.typed([.text("ls"), .typed("\n"), .typed("\n"), .text("pwd")], at: .seconds(11))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    #expect(hold.attempts == [.init(text: "ls", returned: true), .init(text: "pwd", returned: false)])
  }

  @Test("a password field heard of next takes what was typed since the last, over a pause or kept apart, and no more")
  func passwordFieldHeard() {
    var hold = HeldText()
    hold.pause(at: .seconds(10))
    hold.typed([.text("older")], at: .seconds(11))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    hold.fieldHeard(secret: false)
    hold.pause(at: .seconds(20))
    hold.typed([.text("hunter2")], at: .seconds(21))
    hold.aheadMoves()
    var early = hold
    early.fieldHeard(secret: true)
    #expect(early.ahead.isEmpty)
    _ = hold.resume(at: .seconds(22))
    #expect(hold.attempts.count == 2)
    hold.fieldHeard(secret: true)
    #expect(hold.attempts == [.init(text: "older", returned: false)])
  }

  @Test("a password field heard of next takes what may be the password, and never text kept apart as it can't go")
  func refusedIsNoPassword() {
    var hold = HeldText()
    hold.pause(at: .seconds(10))
    hold.typed([.text("hunter2")], at: .seconds(11))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    hold.refuse("a\nb")
    #expect(hold.attempts.count == 2)
    hold.fieldHeard(secret: true)
    #expect(hold.attempts == [.init(text: "a\nb", returned: false, reason: .refused)])
  }

  @Test("where the Mac's focus moved over a pause, each send just before it and what was typed are kept apart")
  func movedKeepsApart() {
    var hold = HeldText()
    hold.sent("make", returned: true, at: .seconds(9))
    hold.typed([.typed("l")], at: .milliseconds(9500))
    hold.pause(at: .seconds(10))
    hold.typed([.typed("s"), .typed("\n")], at: .seconds(11))
    hold.aheadMoves()
    #expect(hold.resume(at: .seconds(12)).isEmpty)
    #expect(hold.attempts == [.init(text: "make", returned: true), .init(text: "ls", returned: true)])
    #expect(!hold.holds)
  }

  @Test("what went exactly at the cutoff before a pause may be lost, and what went just before that arrived")
  func cutoff() {
    var hold = HeldText()
    let cutoff = Duration.seconds(10) - HeldText.late
    hold.sent("ls", returned: true, at: cutoff - .milliseconds(1))
    hold.typed([.typed("a")], at: cutoff - .milliseconds(1))
    hold.sent("pwd", returned: true, at: cutoff)
    hold.typed([.typed("b")], at: cutoff)
    hold.pause(at: .seconds(10))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    #expect(hold.attempts == [.init(text: "pwd", returned: true), .init(text: "b", returned: false)])
  }

  @Test("a click just before a pause, which may be lost, keeps what is typed over it apart, and an earlier one doesn't")
  func clickBeforePause() {
    var hold = HeldText()
    hold.mayMove(at: .milliseconds(9500))
    hold.pause(at: .seconds(10))
    hold.typed([.typed("a")], at: .seconds(11))
    #expect(hold.resume(at: .seconds(12)).isEmpty)
    #expect(hold.attempts == [.init(text: "a", returned: false)])
    hold.pause(at: .seconds(20))
    hold.typed([.typed("b")], at: .seconds(21))
    #expect(hold.resume(at: .seconds(22)) == [.fix(deletes: 0, text: "b")])
  }

  @Test("the focus moving while the picture isn't paused keeps nothing typed over a later pause apart")
  func movedBeforePause() {
    var hold = HeldText()
    hold.aheadMoves()
    hold.pause(at: .seconds(10))
    hold.typed([.typed("a")], at: .seconds(11))
    #expect(!hold.resume(at: .seconds(12)).isEmpty)
  }

  @Test("Clear leaves the uncertain sends, and each goes by its own discard")
  func discards() {
    var hold = HeldText()
    hold.sent("a", returned: false, at: .seconds(9))
    hold.sent("b", returned: true, at: .seconds(9))
    hold.pause(at: .seconds(10))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    hold.cleared()
    #expect(hold.attempts.count == 2)
    #expect(hold.dropAttempt(0) == .init(text: "a", returned: false))
    #expect(hold.attempts == [.init(text: "b", returned: true)])
    #expect(hold.dropAttempt(5) == nil)
  }

  @Test("dictation holds what it writes until Send")
  func dictation() {
    var hold = HeldText()
    hold.dictating = true
    #expect(hold.holds)
    hold.dictating = false
    #expect(!hold.holds)
  }
}
