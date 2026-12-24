import EchoFront
import EchoWire
import Testing

@testable import EchoMobile

struct HeldTextTests {
  // The Mac's field named long ago as an ordinary text one, where nothing typed may be a password.
  private var named: HeldText {
    var hold = HeldText()
    hold.fieldHeard(.text, turned: false, at: .zero)
    return hold
  }

  @Test("a pause holds nothing in the strip: what is typed over it goes, in order, as the picture is back")
  func pausedGoesOnResume() {
    var hold = named
    hold.pause(at: .seconds(10))
    #expect(!hold.holds)
    hold.typed([.typed("l")], at: .seconds(11))
    hold.typed([.typed("s")], at: .seconds(11))
    #expect(hold.ahead == .init(text: "ls", returned: false))
    #expect(hold.resume(at: .seconds(12)) == [.fix(deletes: 0, text: "ls")])
    #expect(hold.ahead == nil)
    #expect(hold.attempts.isEmpty)
  }

  @Test("what goes as the picture is back may be lost in a pause right after, and is kept apart as any other")
  func pausedAgain() {
    var hold = named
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
      var hold = named
      hold.typed([.typed("l")], at: time)
      hold.went(secret: false, at: time)
      hold.pause(at: .seconds(10))
      hold.typed([.typed("s")], at: .seconds(11))
      hold.lateIsLost()
      #expect(hold.resume(at: .seconds(12)) == went)
      #expect(hold.attempts == kept)
    }
  }

  @Test("with a Mac that drops what came late, a key just before a pause keeps typing over it apart, but a modifier")
  func lateKeyIsLost() {
    let before: [(code: UInt16, at: Duration, leaving: Bool, goes: Bool)] = [
      (KeyCode.left, .milliseconds(9500), false, false),
      (KeyCode.left, .milliseconds(9500), true, true),
      (KeyCode.left, .seconds(8), false, true),
      (KeyCode.leftShift, .milliseconds(9500), false, true),
    ]
    for (code, time, leaving, goes) in before {
      var hold = named
      hold.pressed(code, at: time)
      hold.pause(at: .seconds(10), leaving: leaving)
      hold.typed([.typed("s")], at: .seconds(11))
      hold.lateIsLost()
      #expect(hold.resume(at: .seconds(12)).isEmpty != goes)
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
    #expect(moved.attempts.map(\.text) == ["s"])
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
    hold.typed([.text("ls"), .typed("\n"), .typed(" "), .typed("\n"), .text("pwd\u{2028}df")], at: .seconds(11))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    #expect(hold.attempts.map(\.text) == ["ls", "pwd", "df"])
    #expect(hold.attempts.map(\.returned) == [true, true, false])
  }

  @Test("keys alone that went nowhere over a pause are one line, of which a letter is the rest and another key isn't")
  func keysKeptApart() {
    let keys: [(sent: [TypingBuffer.Sent], text: [String], again: Bool)] = [
      ([.typed("\n"), .typed("\n")], ["\n\n"], true),
      ([.typed("\t")], ["\t"], true),
      ([.typed(" ")], [" "], true),
      ([.delete, .delete], ["\u{8}"], true),
      // A Delete held past the last letter typed goes on so, and never into the Mac's own text.
      ([.typed("a"), .delete, .delete], ["\u{8}"], false),
      ([.typed("a"), .delete], [], true),
    ]
    for (sent, text, again) in keys {
      var hold = named
      hold.pause(at: .seconds(10))
      hold.typed(sent, at: .seconds(11))
      hold.aheadMoves()
      _ = hold.resume(at: .seconds(12))
      #expect(hold.attempts.map(\.text) == text)
      #expect(hold.keepsRest([.delete], at: .seconds(12)) == !again)
      #expect(hold.keepsRest([.typed("h")], at: .seconds(12)) == !text.isEmpty)
    }
  }

  @Test("a Return typed as the picture is back is the rest of a line the strip sent just before the pause")
  func returnAfterSent() {
    var hold = HeldText()
    hold.sent("git push", returned: false, at: .milliseconds(9500))
    hold.pause(at: .seconds(10))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    #expect(hold.keepsRest([.typed("\n")], at: .seconds(12)))
  }

  @Test("a password field heard of next takes what was typed since the last, over a pause or kept apart, and no more")
  func passwordFieldHeard() {
    var hold = named
    hold.pause(at: .seconds(10))
    hold.typed([.text("older")], at: .seconds(11))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    hold.fieldHeard(.text, turned: false, at: .seconds(13))
    hold.pause(at: .seconds(20))
    hold.typed([.text("hunter2")], at: .seconds(21))
    hold.aheadMoves()
    var early = hold
    early.fieldHeard(.secret, turned: true, at: .seconds(21))
    #expect(early.ahead == nil)
    _ = hold.resume(at: .seconds(22))
    #expect(hold.attempts.count == 2)
    hold.fieldHeard(.secret, turned: true, at: .seconds(22))
    #expect(hold.attempts == [.init(text: "older", returned: false)])
  }

  @Test("a password field heard of next leaves lines typed before a field was last heard of, and takes those after")
  func heardSinceTyped() {
    var hold = named
    hold.typed([.text("ls"), .typed("\n")], at: .seconds(9))
    hold.fieldHeard(.text, turned: false, at: .milliseconds(9100))
    var later = hold
    later.typed([.text("hunter2")], at: .milliseconds(9500))
    for (var kept, count) in [(hold, 1), (later, 2)] {
      kept.pause(at: .seconds(10))
      kept.aheadMoves()
      var early = kept
      early.fieldHeard(.secret, turned: true, at: .seconds(11))
      _ = early.resume(at: .seconds(12))
      _ = kept.resume(at: .seconds(12))
      #expect(kept.attempts.count == count)
      kept.fieldHeard(.secret, turned: true, at: .seconds(12))
      #expect(kept.attempts == [.init(text: "ls", returned: true)])
      #expect(early.attempts == kept.attempts)
    }
  }

  // Why what is typed over a pause may be a password.
  enum Doubt: CaseIterable {
    case unnamed
    case clicked
    case pressedReturn
    case tappedThePause
    case typedTab
  }

  @Test(
    "what is typed over a pause shows as dots in a field the Mac hasn't named, and after anything that may leave it",
    arguments: Doubt.allCases
  )
  func dots(doubt: Doubt) {
    var hold = doubt == .unnamed ? HeldText() : named
    if doubt == .clicked {
      hold.mayMove(at: .milliseconds(9500))
    }
    if doubt == .pressedReturn {
      hold.pressed(KeyCode.returnKey, at: .milliseconds(9500))
    }
    hold.pause(at: .seconds(10))
    if doubt == .tappedThePause {
      hold.acts(at: .seconds(10))
    }
    let before = doubt == .typedTab ? "\t" : ""
    hold.typed(before.map { .typed($0) } + [.text("hunter2")], at: .seconds(11))
    #expect(hold.ahead == .init(text: before + "hunter2", returned: false, shown: before + "•••••••"))
  }

  @Test("text typed for the text field the Mac names after a click shows as text if it was named before the pause")
  func answered() {
    for (heard, shown) in [(9500, "hi"), (11_000, "••"), (13_000, "••")] {
      var hold = named
      hold.mayMove(at: .seconds(9))
      hold.typed([.typed("h")], at: .milliseconds(9200))
      let steps: [(at: Int, act: (inout HeldText) -> Void)] = [
        (10_000, { $0.pause(at: .seconds(10)) }),
        (10_500, { $0.typed([.typed("i")], at: .milliseconds(10_500)) }),
        (12_000, { _ = $0.resume(at: .seconds(12)) }),
        (heard, { $0.fieldHeard(.text, turned: true, at: .milliseconds(heard)) }),
      ]
      for step in steps.sorted(by: { $0.at < $1.at }) {
        step.act(&hold)
      }
      #expect(hold.attempts.map(\.shown) == [shown])
    }
  }

  @Test("dots never turn into letters, whatever text field the Mac names, and what is typed on after them is dots")
  func dotsForGood() {
    // Whether a Tab went before the pause, lost with the link, and when the Mac names a text field on the new one.
    for (tab, heard) in [(true, 10_500), (true, 15_000), (false, 11_500), (false, 12_500)] {
      var hold = tab ? named : HeldText()
      if tab {
        hold.pressed(KeyCode.tab, at: .milliseconds(9500))
      }
      hold.pause(at: .seconds(10))
      hold.aheadMoves()
      hold.fieldHeard(.unknown, turned: false, at: .seconds(10))
      let steps: [(at: Int, act: (inout HeldText) -> Void)] = [
        (11_000, { $0.typed([.text("hunter")], at: .seconds(11)) }),
        (12_000, { _ = $0.resume(at: .seconds(12)) }),
        (12_900, { $0.typed([.typed("2")], at: .milliseconds(12_900)) }),
        (heard, { $0.fieldHeard(.text, turned: true, at: .milliseconds(heard)) }),
      ]
      for step in steps.sorted(by: { $0.at < $1.at }) {
        step.act(&hold)
      }
      #expect(hold.attempts.map(\.shown) == ["•••••••"])
    }
  }

  // Why the Mac naming a text field says nothing of what was typed over a pause.
  enum Unanswered: CaseIterable {
    case sameField
    case twoWent
    case tappedThePause
    case typedBefore
  }

  @Test(
    "what is typed over a pause shows as dots where the text field the Mac names may not be the one it is for",
    arguments: Unanswered.allCases
  )
  func unanswered(why: Unanswered) {
    var hold = why == .typedBefore ? HeldText() : named
    if why == .typedBefore {
      hold.typed([.text("hunter")], at: .seconds(9))
    }
    if why != .tappedThePause {
      hold.mayMove(at: .milliseconds(9400))
    }
    if why == .twoWent {
      hold.pressed(KeyCode.tab, at: .milliseconds(9500))
    }
    hold.pause(at: .seconds(10))
    if why == .tappedThePause {
      hold.acts(at: .seconds(10))
    }
    hold.fieldHeard(.text, turned: why != .sameField, at: .seconds(11))
    hold.typed([.typed("2")], at: .seconds(11))
    #expect(hold.ahead?.shown == "•")
    _ = hold.resume(at: .seconds(12))
    hold.fieldHeard(.text, turned: why != .sameField, at: .seconds(13))
    hold.fieldHeard(.text, turned: true, at: .seconds(20))
    #expect(hold.attempts.map(\.shown) == [why == .typedBefore ? "•••••••" : "•"])
  }

  @Test("the text field a later click goes to says nothing of a line kept apart before it, which keeps its dots")
  func clickedLater() {
    var hold = HeldText()
    hold.pause(at: .seconds(10))
    hold.typed([.text("hunter2")], at: .seconds(11))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    hold.mayMove(at: .seconds(12))
    hold.fieldHeard(.text, turned: true, at: .seconds(12))
    #expect(hold.attempts.map(\.shown) == ["•••••••"])
  }

  @Test("Discard over a pause lets go of what waits, and not of what went just before it, which may be lost")
  func discardsOnlyWaiting() {
    var hold = named
    hold.typed([.typed("l")], at: .milliseconds(9500))
    hold.pause(at: .seconds(10))
    hold.typed([.typed("s")], at: .seconds(11))
    hold.discardAhead()
    #expect(hold.ahead == nil)
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    #expect(hold.attempts == [.init(text: "l", returned: false)])
  }

  @Test("a password field takes every line with dots, however long ago it was kept apart, and no line without")
  func passwordFieldTakesDots() {
    var hold = named
    hold.pause(at: .seconds(10))
    hold.typed([.text("ls"), .typed("\n"), .text("hunter2")], at: .seconds(11))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    hold.fieldHeard(.text, turned: false, at: .seconds(20))
    #expect(hold.attempts.count == 2)
    hold.fieldHeard(.secret, turned: true, at: .seconds(30))
    #expect(hold.attempts == [.init(text: "ls", returned: true)])
    #expect(!hold.passwordCut)
  }

  @Test("dots cut their password short as its field is named within a few seconds, and not where one is named later")
  func dotsNamedLate() {
    for (late, cut) in [(Duration.milliseconds(2500), true), (HeldText.namedWithin, false)] {
      var hold = named
      hold.pause(at: .seconds(10))
      hold.typed([.text("theis"), .typed("\t"), .text("hunter2")], at: .seconds(11))
      hold.aheadMoves()
      _ = hold.resume(at: .seconds(12))
      hold.fieldHeard(.unknown, turned: false, at: .seconds(12))
      hold.fieldHeard(.secret, turned: true, at: .seconds(12) + late)
      #expect(hold.attempts.isEmpty)
      #expect(hold.passwordCut == cut)
    }
  }

  @Test("dots kept apart as the person looked away cut their password short once its field is named as they are back")
  func dotsNamedOnceBack() {
    var hold = named
    hold.pressed(KeyCode.tab, at: .milliseconds(9500))
    hold.typed([.typed("h")], at: .milliseconds(9600))
    hold.pause(at: .seconds(10))
    hold.typed([.typed("u")], at: .milliseconds(10_200))
    hold.mayMove(at: .milliseconds(10_500), begun: true)
    hold.aheadMoves(loses: false)
    _ = hold.resume(at: .milliseconds(10_500))
    hold.mayMove(at: .milliseconds(11_600), begun: true)
    hold.fieldHeard(.secret, turned: false, at: .milliseconds(11_620))
    #expect(hold.attempts.isEmpty)
    #expect(hold.passwordCut)
  }

  @Test("a password field takes what waits as dots, though a text field that says nothing of it was heard of since")
  func passwordFieldTakesWaitingDots() {
    var hold = HeldText()
    hold.pause(at: .seconds(10))
    hold.typed([.text("hunter2")], at: .seconds(11))
    hold.fieldHeard(.text, turned: false, at: .seconds(11))
    hold.fieldHeard(.secret, turned: true, at: .seconds(12))
    #expect(hold.ahead == nil)
  }

  @Test("a click the Mac had the time to answer, and didn't, left its field for none, so what is typed after it shows")
  func movedNothing() {
    var hold = named
    hold.mayMove(at: .seconds(8))
    hold.typed([.typed("l")], at: .milliseconds(8600))
    hold.pause(at: .seconds(10))
    hold.typed([.typed("s")], at: .seconds(11))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    #expect(hold.attempts == [.init(text: "ls", returned: false)])
  }

  @Test("a line with dots brought back to edit has them again as it makes way for another")
  func putAsideWithDots() {
    var hold = HeldText()
    hold.pause(at: .seconds(10))
    hold.typed([.text("hunter")], at: .seconds(11))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    #expect(hold.bring(0)?.text == "hunter")
    hold.putAside("hunter2")
    #expect(hold.attempts == [.init(text: "hunter2", returned: false, shown: "•••••••")])
  }

  @Test("a password field heard of next takes what may be the password, and never text kept apart as it can't go")
  func refusedIsNoPassword() {
    var hold = named
    hold.pause(at: .seconds(10))
    hold.typed([.text("hunter2")], at: .seconds(11))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    hold.refuse("a\nb")
    #expect(hold.attempts.count == 2)
    hold.fieldHeard(.secret, turned: true, at: .seconds(12))
    #expect(hold.attempts == [.init(text: "a\nb", returned: false, reason: .refused)])
  }

  @Test("where the Mac's focus moved over a pause, each send just before it and what was typed are kept apart")
  func movedKeepsApart() {
    var hold = named
    hold.sent("make", returned: true, at: .seconds(9))
    hold.typed([.typed("l")], at: .milliseconds(9500))
    hold.pause(at: .seconds(10))
    hold.typed([.typed("s"), .typed("\n")], at: .seconds(11))
    hold.aheadMoves()
    #expect(hold.resume(at: .seconds(12)).isEmpty)
    #expect(hold.attempts == [.init(text: "make", returned: true), .init(text: "ls", returned: true)])
    #expect(!hold.holds)
  }

  @Test("what is typed as the picture is back is the rest of what was kept apart, until a second goes without any")
  func rest() {
    var hold = named
    hold.pause(at: .seconds(10))
    hold.typed([.text("hello wor")], at: .seconds(11))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    var time = Duration.seconds(12)
    for character in "ld\nhunter2" {
      time += HeldText.restWithin - .milliseconds(1)
      hold.typesOn(at: time, isRest: false)
      hold.typed([.typed(character)], at: time)
    }
    #expect(
      hold.attempts == [
        .init(text: "hello world", returned: true), .init(text: "hunter2", returned: false, shown: "•••••••"),
      ]
    )
    time += HeldText.restWithin
    #expect(!hold.keepsRest(at: time))
    var fixed = hold
    fixed.typesOn(at: time, isRest: true)
    fixed.typed([.fix(deletes: 1, text: "3")], at: time)
    #expect(fixed.attempts.last?.text == "hunter3")
    hold.typesOn(at: time, isRest: false)
    #expect(!hold.joins)
    #expect(hold.attempts.count == 2)
  }

  @Test("a click, text, a key or the line let go ends the rest of it, and a modifier or an older line let go doesn't")
  func endsRest() {
    let acts: [(act: (inout HeldText) -> Void, still: Bool)] = [
      ({ $0.mayMove(at: .seconds(12)) }, false),
      ({ $0.pressed(KeyCode.left, at: .seconds(12)) }, false),
      ({ $0.pressed(KeyCode.leftShift, at: .seconds(12)) }, true),
      ({ $0.went(secret: false, at: .seconds(12)) }, false),
      ({ $0.dropAttempt(1) }, false),
      ({ $0.dropAttempt(0) }, true),
    ]
    for (act, still) in acts {
      var hold = named
      hold.refuse("a\nb")
      hold.pause(at: .seconds(10))
      hold.typed([.text("hello wor")], at: .seconds(11))
      hold.aheadMoves()
      _ = hold.resume(at: .seconds(12))
      act(&hold)
      #expect(hold.keepsRest(at: .seconds(12)) == still)
    }
  }

  @Test("what a pause kept apart takes the rest of it over the next pause, and after it as long again, but not later")
  func restOverNextPause() {
    let over = Duration.seconds(12) + HeldText.restWithin + HeldText.late
    for (next, joins) in [(over - .milliseconds(1), true), (over, false)] {
      var hold = named
      hold.pause(at: .seconds(10))
      hold.typed([.text("hello wor")], at: .seconds(11))
      hold.aheadMoves()
      _ = hold.resume(at: .seconds(12))
      hold.pause(at: next)
      var typing = hold
      typing.typesOn(at: .seconds(16), isRest: false)
      typing.typed([.typed("l")], at: .seconds(16))
      #expect(typing.ahead == (joins ? nil : .init(text: "l", returned: false)))
      #expect(typing.resume(at: .seconds(20)).isEmpty == joins)
      #expect(typing.attempts.map(\.text) == [joins ? "hello worl" : "hello wor"])
      _ = hold.resume(at: .seconds(20))
      #expect(hold.keepsRest(at: .seconds(20) + HeldText.restWithin - .milliseconds(1)) == joins)
    }
  }

  @Test("leaving Echo ends the rest of what a pause kept apart, which stays")
  func leavingEndsRest() {
    var hold = named
    hold.pause(at: .seconds(10))
    hold.typed([.text("hello wor")], at: .seconds(11))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    hold.pause(at: .seconds(12), leaving: true)
    hold.typed([.text("ld")], at: .seconds(12))
    #expect(hold.resume(at: .seconds(12)) == [.fix(deletes: 0, text: "ld")])
    #expect(hold.attempts.map(\.text) == ["hello wor"])
  }

  @Test("what is typed after a pause that kept nothing from the Mac is no rest, though where it goes may have changed")
  func noRest() {
    var hold = named
    hold.pause(at: .seconds(10))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    #expect(!hold.keepsRest(at: .seconds(12)))
  }

  @Test("a password field takes what may be the password, though an older line was let go meanwhile")
  func olderLineLetGo() {
    var hold = named
    hold.refuse("a\nb")
    hold.pause(at: .seconds(10))
    hold.typed([.text("hunter2")], at: .seconds(11))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    hold.dropAttempt(0)
    hold.fieldHeard(.secret, turned: true, at: .seconds(12))
    #expect(hold.attempts.isEmpty)
  }

  @Test("a password field clicked into after a pause takes nothing kept apart, as that was typed for the field before")
  func clickedIntoPassword() {
    var hold = named
    hold.pause(at: .seconds(10))
    hold.typed([.text("hello")], at: .seconds(11))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    hold.mayMove(at: .seconds(12))
    hold.fieldHeard(.secret, turned: true, at: .seconds(12))
    #expect(hold.attempts.map(\.text) == ["hello"])
  }

  @Test("a line that makes way for another, and a word chosen late, stand after what was typed before them")
  func laterStandAfter() {
    let later: [(inout HeldText) -> Void] = [
      { $0.putAside("make") },
      { $0.wordChosen([.text("make")]) },
    ]
    for add in later {
      var hold = named
      hold.pause(at: .seconds(10))
      hold.typed([.text("ls")], at: .seconds(11))
      hold.aheadMoves()
      _ = hold.resume(at: .seconds(12))
      add(&hold)
      #expect(hold.attempts.map(\.text) == ["ls", "make"])
    }
  }

  @Test("what went exactly at the cutoff before a pause may be lost, and what went just before that arrived")
  func cutoff() {
    var hold = named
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
    #expect(hold.attempts.map(\.text) == ["a"])
    hold.pause(at: .seconds(20))
    hold.typed([.typed("b")], at: .seconds(21))
    #expect(hold.resume(at: .seconds(22)) == [.fix(deletes: 0, text: "b")])
  }

  @Test("focus newly placed over a pause is where a Tab, Return or Esc sent just before took it, one for each")
  func answersKeys() {
    let keys: [(sent: [(code: UInt16, at: Duration)], before: Int, over: Int, goes: Bool)] = [
      ([(KeyCode.tab, .milliseconds(9500))], 0, 1, true),
      ([(KeyCode.tab, .milliseconds(9500))], 0, 2, false),
      ([(KeyCode.tab, .milliseconds(9500)), (KeyCode.escape, .milliseconds(9500))], 0, 2, true),
      ([(KeyCode.returnKey, .milliseconds(9500))], 1, 1, false),
      ([(KeyCode.tab, .seconds(8))], 0, 1, false),
      ([(KeyCode.left, .milliseconds(9500))], 0, 1, false),
    ]
    for (sent, before, over, goes) in keys {
      var hold = named
      for (code, time) in sent {
        hold.pressed(code, at: time)
      }
      for _ in 0..<before {
        hold.fieldHeard(.text, turned: true, at: .milliseconds(9600))
      }
      hold.pause(at: .seconds(10))
      hold.typed([.typed("s")], at: .seconds(11))
      for _ in 0..<over {
        hold.fieldHeard(.text, turned: true, at: .seconds(11))
      }
      #expect(hold.resume(at: .seconds(12)).isEmpty != goes)
    }
  }

  @Test("once a password field took what waited over a pause, nothing typed after it goes by itself, and else it does")
  func dropsTheRest() {
    for waited in ["", "h"] {
      var hold = named
      hold.pressed(KeyCode.tab, at: .milliseconds(9500))
      hold.pressed(KeyCode.tab, at: .milliseconds(9500))
      hold.pause(at: .seconds(10))
      hold.typed(waited.map { .typed($0) }, at: .seconds(11))
      hold.fieldHeard(.secret, turned: true, at: .seconds(11))
      hold.fieldHeard(.text, turned: true, at: .seconds(11))
      hold.typed([.typed("u"), .typed("\n")], at: .seconds(11))
      #expect(hold.resume(at: .seconds(12)).isEmpty != waited.isEmpty)
    }
  }

  @Test("a password a pause cut short is one until a late Delete, ⌥Delete, ⇧Tab, a click or a field of another kind")
  func passwordCut() {
    let read = Duration.seconds(11) + HeldText.slip
    let acts: [(act: (inout HeldText) -> Void, still: Bool)] = [
      ({ $0.pressed(KeyCode.escape, at: .seconds(60)) }, true),
      // The Mac's answer to a click or a Tab from before the pause, told as the picture is back.
      ({ $0.fieldHeard(.secret, turned: true, at: .milliseconds(12_100)) }, true),
      ({ $0.fieldHeard(.unknown, turned: true, at: .seconds(13)) }, true),
      ({ $0.fieldHeard(.text, turned: false, at: .seconds(13)) }, false),
      ({ $0.fieldHeard(.notText, turned: true, at: .seconds(13)) }, false),
      ({ $0.pressed(KeyCode.delete, at: read - .milliseconds(1)) }, true),
      ({ $0.pressed(KeyCode.delete, at: read) }, false),
      ({ _ = ($0.keepsPassword([.typed("u")], at: read), $0.pressed(KeyCode.delete, at: read)) }, true),
      ({ _ = ($0.keepsPassword([.typed("\n")], at: read), $0.pressed(KeyCode.delete, at: read)) }, false),
      ({ $0.pressed(KeyCode.delete, with: .option, at: .seconds(12)) }, false),
      ({ $0.pressed(KeyCode.tab, with: .shift, at: .seconds(12)) }, false),
      ({ $0.mayMove(at: .seconds(13)) }, false),
      ({ $0.mayMove(at: .seconds(13), begun: true) }, true),
    ]
    for (act, still) in acts {
      var hold = named
      hold.pause(at: .seconds(10))
      hold.typed([.typed("h")], at: .seconds(11))
      hold.fieldHeard(.secret, turned: true, at: .seconds(11))
      // Over the pause nothing goes, and the letters were typed for wherever a key sent before it takes the focus.
      hold.acts(at: .seconds(11))
      hold.fieldHeard(.secret, turned: true, at: .seconds(11))
      _ = hold.resume(at: .seconds(12))
      #expect(hold.passwordCut)
      act(&hold)
      #expect(hold.passwordCut == still)
    }
  }

  @Test("of a password a pause cut short nothing but a Delete goes, however late, and over the pause not even that")
  func clearsPassword() {
    var hold = HeldText()
    let typed: [[TypingBuffer.Sent]] = [[.typed("h")], [.text("un")], [.typed(" ")], [.typed("\n")], [.delete]]
    hold.pause(at: .seconds(10))
    let over = typed.map { hold.keepsPassword($0, at: .seconds(11)) }
    _ = hold.resume(at: .seconds(12))
    let after = typed.map { hold.keepsPassword($0, at: .seconds(60)) }
    #expect(over == [true, true, true, true, true])
    #expect(after == [true, true, true, true, false])
  }

  @Test("a Return alone lost over a pause cuts no password short, and a Tab or a Delete alone does")
  func keysOfPassword() {
    for (key, cuts) in [(TypingBuffer.Sent.typed("\n"), false), (.typed("\t"), true), (.delete, true)] {
      var hold = HeldText()
      hold.went(secret: true, at: .milliseconds(9500))
      hold.pause(at: .seconds(10))
      let kept = hold.keepsPassword([key], at: .seconds(11))
      _ = hold.resume(at: .seconds(12))
      #expect(kept)
      #expect(hold.passwordCut == cuts)
    }
  }

  @Test("what went into a password field just before a pause that may have lost it cuts the password short")
  func passwordBeforePause() {
    let before: [(at: Duration, secret: Bool, lost: Bool, cut: Bool)] = [
      (.milliseconds(9500), true, true, true),
      (.milliseconds(9500), true, false, false),
      (.milliseconds(9500), false, true, false),
      (.seconds(8), true, true, false),
    ]
    for (time, secret, lost, cut) in before {
      var hold = named
      hold.went(secret: secret, at: time)
      hold.pause(at: .seconds(10))
      if lost {
        hold.aheadMoves()
      }
      _ = hold.resume(at: .seconds(12))
      #expect(hold.passwordCut == cut)
    }
  }

  @Test("a click just before a pause that the Mac never answered may be lost, and a password typed after it with it")
  func passwordAfterLostClick() {
    let clicks: [(goes: (inout HeldText) -> Void, cut: Bool)] = [
      ({ $0.mayMove(at: .seconds(9)) }, true),
      ({ $0.mayMove(at: .seconds(8)) }, false),
      ({ _ = ($0.mayMove(at: .seconds(9)), $0.fieldHeard(.secret, turned: true, at: .milliseconds(9100))) }, false),
      // ⌘ alone loses nothing, and says nothing of a click before it.
      ({ $0.mayMove(at: .seconds(9), begun: true) }, false),
      ({ _ = ($0.mayMove(at: .seconds(9)), $0.mayMove(at: .milliseconds(9200), begun: true)) }, true),
      ({ _ = ($0.mayMove(at: .seconds(7)), $0.mayMove(at: .seconds(9), begun: true)) }, false),
    ]
    for (goes, cut) in clicks {
      var hold = named
      hold.fieldHeard(.secret, turned: true, at: .seconds(5))
      goes(&hold)
      hold.went(secret: true, at: .milliseconds(9500))
      hold.pause(at: .seconds(10))
      hold.acts(at: .seconds(11))
      _ = hold.resume(at: .seconds(12))
      #expect(hold.passwordCut == cut)
    }
  }

  // What was typed and pressed just before a pause, before the Mac named the password field it went into.
  enum BeforeNamed: CaseIterable {
    case tabThenLetters
    case clickThenLetters
    case lettersThenReturn
    case lettersThenTab
    case lettersThenClick
  }

  @Test(
    "letters typed just before the Mac names their field a password's cut the password short once they may be lost",
    arguments: BeforeNamed.allCases,
    [true, false]
  )
  func passwordBeforeNamed(typed: BeforeNamed, over: Bool) {
    var hold = named
    if over {
      hold.pause(at: .seconds(10))
    }
    let time = Duration.milliseconds(over ? 10_500 : 9500)
    let letters = { (hold: inout HeldText) in
      hold.typed([.typed("h")], at: time)
      if !over {
        hold.went(secret: false, at: time)
      }
    }
    let press = { (hold: inout HeldText, code: UInt16, key: Character) in
      hold.typed([.typed(key)], at: time)
      if !over {
        hold.pressed(code, at: time)
      }
    }
    switch typed {
    case .tabThenLetters:
      press(&hold, KeyCode.tab, "\t")
      letters(&hold)
    case .clickThenLetters:
      over ? hold.acts(at: time) : hold.mayMove(at: time)
      letters(&hold)
    case .lettersThenReturn:
      letters(&hold)
      press(&hold, KeyCode.returnKey, "\n")
    case .lettersThenTab:
      letters(&hold)
      press(&hold, KeyCode.tab, "\t")
    case .lettersThenClick:
      letters(&hold)
      over ? hold.acts(at: time) : hold.mayMove(at: time)
    }
    if !over {
      hold.pause(at: .seconds(10))
    }
    hold.aheadMoves()
    var early = hold
    early.fieldHeard(.secret, turned: true, at: .seconds(11))
    _ = early.resume(at: .seconds(12))
    _ = hold.resume(at: .seconds(12))
    hold.fieldHeard(.secret, turned: true, at: .milliseconds(12_100))
    let cuts = typed != .lettersThenTab && typed != .lettersThenClick
    #expect(hold.passwordCut == cuts)
    #expect(early.passwordCut == cuts)
  }

  @Test("letters of a password that arrived cut nothing short, though a click just before them took the focus there")
  func passwordArrived() {
    for tapsThePause in [false, true] {
      var hold = named
      hold.mayMove(at: .milliseconds(9400))
      hold.typed([.typed("h")], at: .milliseconds(9500))
      hold.went(secret: false, at: .milliseconds(9500))
      hold.pause(at: .seconds(10))
      hold.fieldHeard(.secret, turned: true, at: .seconds(11))
      if tapsThePause {
        hold.acts(at: .seconds(11))
      }
      _ = hold.resume(at: .seconds(12))
      #expect(!hold.passwordCut)
    }
  }

  @Test("a password field heard of a while after a line was kept apart cuts no password short")
  func passwordFieldLater() {
    var hold = named
    hold.pause(at: .seconds(10))
    hold.typed([.text("hello")], at: .seconds(11))
    hold.aheadMoves()
    _ = hold.resume(at: .seconds(12))
    hold.fieldHeard(.secret, turned: true, at: .seconds(30))
    #expect(!hold.passwordCut)
  }

  @Test("the Mac's focus moving by itself just before a pause keeps what is typed over it apart, and earlier doesn't")
  func movedBeforePause() {
    for (moved, goes) in [(Duration.milliseconds(9500), false), (.seconds(8), true)] {
      var hold = named
      hold.fieldHeard(.text, turned: true, at: moved)
      hold.pause(at: .seconds(10))
      hold.typed([.typed("a")], at: .seconds(11))
      #expect(hold.resume(at: .seconds(12)).isEmpty != goes)
    }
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
}
