import EchoFront
import Testing

@testable import EchoMobile

struct DictatedTextTests {
  // What the Mac has of `words`, dictated after `typed`.
  private func dictated(_ words: String, after typed: String = "", whole: Bool = false) -> DictatedText {
    var dictated = DictatedText(after: typed, whole: whole)
    _ = dictated.type(words, after: typed)
    return dictated
  }

  // The fix that only adds `text`; nothing for none.
  private func adds(_ text: String) -> [TypingBuffer.Sent] {
    text.isEmpty ? [] : [.fix(deletes: 0, text: text)]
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
      ("Ok\n", "Okay then\nBye", "Bye"),
    ]
  )
  func paused(went: String, now: String, goes: String) {
    var dictated = dictated(went)
    dictated.keep(.pause)
    #expect(!dictated.owes(now))
    #expect(dictated.settle(now) == adds(goes))
    #expect(!dictated.owes(now))
  }

  @Test(
    "at another place nothing said before goes, not even the rest of its last word, and the next word begins there",
    arguments: [
      ("see you to", "See you tomorrow", ""),
      ("see you to", "see you tomorrow morning", "morning"),
      ("hello world", "Hello world.", ""),
      ("hello world", "Hello world. How are", "How are"),
      ("hello ", "hello world", "world"),
      ("hola", "Hola. ¿Cómo estás?", "¿Cómo estás?"),
      ("Bonjour", "Bonjour !", ""),
      ("今天", "今天，天气", "天气"),
      ("今日は", "今日はいい天気", "いい天気"),
      ("สวัสดี", "สวัสดีครับ", "ครับ"),
    ]
  )
  func elsewhere(went: String, now: String, goes: String) {
    var dictated = dictated(went)
    dictated.keep(.move)
    #expect(dictated.change(to: now, takesBack: false) == adds(goes))
  }

  @Test(
    "after a key by hand the next word goes with the space before it, and none of the word it cut short",
    arguments: [
      ("Hello wor", "Hello world", ""),
      ("Hello wor", "Hello world again", " again"),
      ("hello", "Hello. “How", " “How"),
      ("hello ", "hello world", " world"),
      ("今日は", "今日はいい天気", "いい天気"),
      ("Hello world.", "Hello world how are you", " how are you"),
      ("5%", "5 percent of", " of"),
    ]
  )
  func keyByHand(went: String, now: String, goes: String) {
    var dictated = dictated(went)
    dictated.keep(.key)
    #expect(dictated.change(to: now, takesBack: false) == adds(goes))
  }

  @Test("a mark iOS drops again after a key by hand takes no word that came after it with it")
  func markDropped() {
    var dictated = dictated("Hello world")
    dictated.keep(.key)
    #expect(dictated.change(to: "Hello world, how", takesBack: false) == adds(" how"))
    #expect(dictated.settle("Hello world how are") == adds(" are"))
  }

  @Test("what was said at another place changes there, up to where it began and no space before it")
  func changesElsewhere() {
    var dictated = dictated("Hello", after: "Note: ")
    dictated.keep(.move)
    #expect(dictated.change(to: "Note: Hello “how", takesBack: false) == adds("“how"))
    #expect(dictated.change(to: "Note: Hello “how are", takesBack: false) == adds(" are"))
    #expect(dictated.change(to: "Note: ", takesBack: true).isEmpty)
    #expect(dictated.type("Hello. “How are you?”", after: "Note: ").isEmpty)
    #expect(dictated.settle("Note: Hello. “How are you?”") == [.fix(deletes: 7, text: "How are you?”")])
  }

  @Test("after words said at another place a pause leaves the space before the next word in")
  func pausedElsewhere() {
    var dictated = dictated("hello")
    dictated.keep(.move)
    _ = dictated.change(to: "hello how", takesBack: false)
    dictated.keep(.pause)
    #expect(dictated.change(to: "hello how are", takesBack: false) == adds(" are"))
  }

  @Test("a pause or a key by hand just after a click leaves the next word where the click went")
  func moveThenKey() {
    var dictated = dictated("hello")
    dictated.keep(.move)
    dictated.keep(.key)
    dictated.keep(.pause)
    #expect(dictated.change(to: "hello how", takesBack: false) == adds("how"))
  }

  @Test("a word first heard in a sentence's final words goes, where the next one does, and none of those before it")
  func finalWordsElsewhere() {
    var dictated = dictated(" hello")
    dictated.keep(.move)
    #expect(dictated.change(to: "", takesBack: true).isEmpty)
    #expect(dictated.type(" ", after: "").isEmpty)
    #expect(dictated.type("Hello world.", after: " ") == adds("world."))
    #expect(dictated.type(" Bye", after: " Hello world.") == adds(" Bye"))
  }

  @Test(
    "what a sentence ends in goes with the next one after a pause, its space alone after a key, and nothing elsewhere",
    arguments: [(DictatedText.Gap.pause, ". bye"), (.key, " bye"), (.move, "bye")]
  )
  func nextSentence(gap: DictatedText.Gap, goes: String) {
    var dictated = dictated("hello")
    _ = dictated.change(to: "", takesBack: true)
    #expect(dictated.type("Hello. ", after: "").isEmpty)
    dictated.keep(gap)
    #expect(dictated.type("bye", after: "Hello. ") == adds(goes))
  }

  @Test("before a line break said at another place the old word may still grow, and after it all the words go")
  func lineBreakElsewhere() {
    var dictated = dictated("see you to")
    dictated.keep(.move)
    #expect(dictated.change(to: "see you tom\nbye", takesBack: false).isEmpty)
    #expect(dictated.change(to: "see you tomorrow\nbye", takesBack: false).isEmpty)
    #expect(dictated.press("see you tomorrow\n- bye now") == [.typed("\n")] + adds("- bye now"))
  }

  @Test("a line break that waits in a guess as a pause or a key by hand comes is still pressed once it is final")
  func lineBreakOverPause() {
    for gap in [DictatedText.Gap.pause, .key] {
      var dictated = dictated("Dear Anna,")
      _ = dictated.change(to: "Dear Anna,\nhow are", takesBack: false)
      dictated.keep(gap)
      _ = dictated.change(to: "", takesBack: true)
      #expect(dictated.type("Dear Anna,\nHow are you?", after: "") == [.typed("\n")] + adds("How are you?"))
    }
  }

  @Test("a guess taken back after a pause, then given again, never goes a second time")
  func takenBackThenGiven() {
    var dictated = dictated(" hello world")
    dictated.keep(.pause)
    #expect(dictated.settle("").isEmpty)
    #expect(dictated.settle(" ").isEmpty)
    #expect(dictated.settle(" Hello, world now") == adds(" now"))
  }

  @Test(
    "an arrow, a Space or a Return takes what is said next to a place of its own, but no other key, a modifier least",
    arguments: [
      (KeyCode.left, DictatedText.Gap.move), (KeyCode.space, .move), (KeyCode.returnKey, .move),
      (KeyCode.delete, .key), (KeyCode.b, .key), (KeyCode.leftShift, .pause),
    ]
  )
  func gaps(code: UInt16, gap: DictatedText.Gap) {
    #expect(DictatedText.Gap(after: code) == gap)
  }

  @Test("a phrase that goes whole waits for its final words or its time, then goes once and never with a Delete")
  func whole() {
    var dictated = dictated("he", whole: true)
    #expect(dictated.owes("he"))
    #expect(dictated.type("llo", after: "he").isEmpty)
    #expect(dictated.change(to: "hello word", takesBack: false).isEmpty)
    #expect(dictated.change(to: "", takesBack: true).isEmpty)
    #expect(dictated.type("Hello world.", after: "") == adds("Hello world."))
    #expect(dictated.type(" by", after: "Hello world.").isEmpty)
    #expect(dictated.settle("Hello world. by") == adds(" by"))
    #expect(!dictated.owes("Hello world. by"))
    #expect(dictated.settle("Hello world. Bye now") == adds(" now"))
  }

  @Test("a phrase that goes whole at another place goes from its first new word on, one first heard in the final ones")
  func wholeElsewhere() {
    var dictated = dictated("hello", whole: true)
    _ = dictated.settle("hello")
    dictated.keep(.move)
    #expect(dictated.change(to: "hello next", takesBack: false).isEmpty)
    #expect(dictated.change(to: "", takesBack: true).isEmpty)
    #expect(dictated.type("Hello next.", after: "") == adds("next."))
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
    #expect(dictated.type("\nGit status", after: "") == [.typed("\n")] + adds("Git status"))
    #expect(dictated.type("\n", after: "\nGit status") == [.typed("\n")])
  }

  @Test("a line break that had its time and may not go yet is owed no more, and is pressed once iOS types it")
  func lineBreakAfterWhole() {
    var dictated = dictated("git status", whole: true)
    #expect(dictated.settle("git status\n") == adds("git status"))
    #expect(!dictated.owes("git status\n"))
    #expect(dictated.change(to: "", takesBack: true).isEmpty)
    #expect(dictated.type("Git status\n", after: "") == [.typed("\n")])
  }

  @Test("a guess goes up to a line break in it, which may be no line break in the end, and on once iOS takes it back")
  func refuses() {
    var dictated = DictatedText(after: "")
    #expect(dictated.settle("Dear Anna,\nhow are") == adds("Dear Anna,"))
    #expect(dictated.refused == "\nhow are")
    #expect(dictated.settle("Dear Anna, how are") == adds(" how are"))
    #expect(dictated.refused.isEmpty)
  }

  @Test("a Return by hand is pressed where the final words are fewer than went before a pause")
  func returnAfterFewer() {
    var dictated = dictated("Hello world uh")
    dictated.keep(.pause)
    #expect(dictated.press("Hello world.\n") == [.typed("\n")])
  }

  @Test("a change waits twice as long as iOS was seen to take from one to the next, and no more")
  func settling() {
    let slowest = Duration.milliseconds(50)
    #expect(DictatedText.settling == slowest * 2)
  }
}
