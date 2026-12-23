import Testing

@testable import EchoMobile

struct DictatedTextTests {
  // What the Mac has of `words`, dictated after `typed`.
  private func dictated(_ words: String, after typed: String = "", whole: Bool = false) -> DictatedText {
    var dictated = DictatedText(after: typed, whole: whole)
    _ = dictated.type(words, after: typed)
    return dictated
  }

  @Test(
    "once a pause may have lost what went, changes to it are left out, and what iOS adds goes on",
    arguments: [
      ("hello world how", "Hello world, how are you?", " are you?"),
      ("put it there", "Put it in their house", " house"),
      ("go by", "go home now", " now"),
      ("see you to", "see you tomorrow", "morrow"),
      ("我们去", "我们取公园玩", "公园玩"),
      ("hello world", "Hello, wor", ""),
      ("hello world", "", ""),
      ("Dear Anna how are", "Dear Anna,\nhow are you?", " you?"),
      ("dear Anna\n", "Dear Anna\nhow are you?", "how are you?"),
    ]
  )
  func paused(went: String, now: String, goes: String) {
    var dictated = dictated(went)
    dictated.keep(elsewhere: false)
    #expect(!dictated.owes(now))
    #expect(dictated.settle(now) == (goes.isEmpty ? [] : [.fix(deletes: 0, text: goes)]))
    #expect(!dictated.owes(now))
  }

  @Test(
    "at another place nothing said before goes, not even the rest of its last word, and the next word begins there",
    arguments: [
      ("see you to", "see you tomorrow", ""),
      ("see you to", "see you tomorrow morning", "morning"),
      ("hello world", "Hello world.", ""),
      ("hello world", "Hello world. How are", "How are"),
      ("hello ", "hello world", "world"),
      ("今天", "今天，天气", "天气"),
    ]
  )
  func elsewhere(went: String, now: String, goes: String) {
    var dictated = dictated(went)
    dictated.keep(elsewhere: true)
    #expect(dictated.change(to: now, takesBack: false) == (goes.isEmpty ? [] : [.fix(deletes: 0, text: goes)]))
  }

  @Test("what was said at another place changes there, up to where it began and no space before it")
  func changesElsewhere() {
    var dictated = dictated("Hello", after: "Note: ")
    dictated.keep(elsewhere: true)
    #expect(dictated.change(to: "Note: Hello how", takesBack: false) == [.fix(deletes: 0, text: "how")])
    #expect(dictated.change(to: "Note: ", takesBack: true).isEmpty)
    #expect(dictated.type("Hello. How are you?", after: "Note: ").isEmpty)
    #expect(dictated.settle("Note: Hello. How are you?") == [.fix(deletes: 3, text: "How are you?")])
  }

  @Test("a phrase begun at another place goes there, though nothing parts it from the one before, as in Thai")
  func phraseElsewhere() {
    var dictated = dictated("สวัสดี")
    dictated.keep(elsewhere: true)
    #expect(dictated.type("ครับ", after: "สวัสดี") == [.fix(deletes: 0, text: "ครับ")])
  }

  @Test("after words said at another place a pause leaves the space before the next word in")
  func pausedElsewhere() {
    var dictated = dictated("hello")
    dictated.keep(elsewhere: true)
    _ = dictated.change(to: "hello how", takesBack: false)
    dictated.keep(elsewhere: false)
    #expect(dictated.change(to: "hello how are", takesBack: false) == [.fix(deletes: 0, text: " are")])
  }

  @Test("a sentence's final words are of the place it was begun at, a word more of it too, and the next one's go on")
  func finalWordsElsewhere() {
    var dictated = dictated(" hello")
    dictated.keep(elsewhere: true)
    #expect(dictated.change(to: "", takesBack: true).isEmpty)
    #expect(dictated.type(" ", after: "").isEmpty)
    #expect(dictated.type("Hello world.", after: " ").isEmpty)
    #expect(dictated.type("Bye", after: " Hello world.") == [.fix(deletes: 0, text: "Bye")])
  }

  @Test("before a line break said at another place the old word may still grow, and after it all the words go")
  func lineBreakElsewhere() {
    var dictated = dictated("see you to")
    dictated.keep(elsewhere: true)
    #expect(dictated.change(to: "see you tom\nbye", takesBack: false).isEmpty)
    #expect(dictated.change(to: "see you tomorrow\nbye", takesBack: false).isEmpty)
    #expect(dictated.press("see you tomorrow\nbye now") == [.typed("\n"), .fix(deletes: 0, text: "bye now")])
  }

  @Test("a guess taken back after a pause, then given again, never goes a second time")
  func takenBackThenGiven() {
    var dictated = dictated(" hello world")
    dictated.keep(elsewhere: false)
    #expect(dictated.settle("").isEmpty)
    #expect(dictated.settle(" ").isEmpty)
    #expect(dictated.settle(" Hello, world now") == [.fix(deletes: 0, text: " now")])
  }

  @Test("a phrase that goes whole waits for its final words or its time, then goes once and never with a Delete")
  func whole() {
    var dictated = dictated("he", whole: true)
    #expect(dictated.owes("he"))
    #expect(dictated.change(to: "hello word", takesBack: false).isEmpty)
    #expect(dictated.change(to: "", takesBack: true).isEmpty)
    #expect(dictated.type("Hello world.", after: "") == [.fix(deletes: 0, text: "Hello world.")])
    #expect(dictated.type(" by", after: "Hello world.").isEmpty)
    #expect(dictated.settle("Hello world. by") == [.fix(deletes: 0, text: " by")])
    #expect(!dictated.owes("Hello world. by"))
    #expect(dictated.settle("Hello world. Bye now") == [.fix(deletes: 0, text: " now")])
  }

  @Test("once words go whole, nothing that went before is deleted for a change")
  func wholeFromNowOn() {
    var dictated = dictated("hello word")
    dictated.whole = true
    #expect(dictated.settle("hello world").isEmpty)
  }

  @Test("in a phrase that goes whole a line break is pressed with the final words, and one by hand at once")
  func wholeLineBreak() {
    var dictated = dictated("\ngit", whole: true)
    #expect(dictated.owes("\ngit"))
    #expect(dictated.change(to: "", takesBack: true).isEmpty)
    #expect(dictated.type("\nGit status", after: "") == [.typed("\n"), .fix(deletes: 0, text: "Git status")])
    #expect(dictated.type("\n", after: "\nGit status") == [.typed("\n")])
  }

  @Test("a line break that had its time and may not go yet is owed no more, and is pressed once iOS types it")
  func lineBreakAfterWhole() {
    var dictated = dictated("git status", whole: true)
    #expect(dictated.settle("git status\n") == [.fix(deletes: 0, text: "git status")])
    #expect(!dictated.owes("git status\n"))
    #expect(dictated.change(to: "", takesBack: true).isEmpty)
    #expect(dictated.type("Git status\n", after: "") == [.typed("\n")])
  }

  @Test("a guess goes up to a line break in it, which may be no line break in the end, and on once iOS takes it back")
  func refuses() {
    var dictated = DictatedText(after: "")
    #expect(dictated.settle("Dear Anna,\nhow are") == [.fix(deletes: 0, text: "Dear Anna,")])
    #expect(dictated.refused == "\nhow are")
    #expect(dictated.settle("Dear Anna, how are") == [.fix(deletes: 0, text: " how are")])
    #expect(dictated.refused.isEmpty)
  }

  @Test("a Return by hand is pressed where the final words are fewer than went before a pause")
  func returnAfterFewer() {
    var dictated = dictated("Hello world uh")
    dictated.keep(elsewhere: false)
    #expect(dictated.press("Hello world.\n") == [.typed("\n")])
  }

  @Test("a change waits twice as long as iOS was seen to take from one to the next, and no more")
  func settling() {
    let slowest = Duration.milliseconds(50)
    #expect(DictatedText.settling == slowest * 2)
  }
}
