import Testing

@testable import EchoMobile

struct DictatedTextTests {
  @Test(
    "once the Mac's caret may have moved, changes to what went are left out, and only what is said next goes",
    arguments: [
      ("hello world how", "Hello world, how are you?", " are you?"),
      ("put it there", "Put it in their house", " house"),
      ("go by", "go home now", " now"),
      ("我们去", "我们取公园玩", "公园玩"),
      ("hello world", "Hello, wor", ""),
      ("hello world", "", ""),
      ("Dear Anna how are", "Dear Anna,\nhow are you?", " you?"),
    ]
  )
  func movedAway(went: String, now: String, goes: String) {
    var dictated = DictatedText(after: "")
    _ = dictated.settle(went)
    dictated.keep()
    #expect(!dictated.owes(now))
    #expect(dictated.settle(now) == (goes.isEmpty ? [] : [.fix(deletes: 0, text: goes)]))
    #expect(!dictated.owes(now))
  }

  @Test("a guess taken back after the Mac's caret may have moved, then given again, never goes a second time")
  func takenBackThenGiven() {
    var dictated = DictatedText(after: "")
    _ = dictated.settle(" hello world")
    dictated.keep()
    #expect(dictated.settle("").isEmpty)
    #expect(dictated.settle(" ").isEmpty)
    #expect(dictated.settle(" Hello, world now") == [.fix(deletes: 0, text: " now")])
  }

  @Test("a guess goes up to a line break in it, which may be no line break in the end, and on once iOS takes it back")
  func refuses() {
    var dictated = DictatedText(after: "")
    #expect(dictated.settle("Dear Anna,\nhow are") == [.fix(deletes: 0, text: "Dear Anna,")])
    #expect(dictated.refused == "\nhow are")
    #expect(dictated.settle("Dear Anna, how are") == [.fix(deletes: 0, text: " how are")])
    #expect(dictated.refused.isEmpty)
  }

  @Test("a Return by hand is pressed where the final words are fewer than went before the Mac's caret may have moved")
  func returnAfterFewer() {
    var dictated = DictatedText(after: "")
    _ = dictated.settle("Hello world uh")
    dictated.keep()
    #expect(dictated.type("Hello world.\n") == [.typed("\n")])
  }

  @Test("a change waits twice as long as iOS was seen to take from one to the next, and no more")
  func settling() {
    let slowest = Duration.milliseconds(50)
    #expect(DictatedText.settling == slowest * 2)
  }
}
