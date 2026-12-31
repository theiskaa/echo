import EchoUI
import Testing

@testable import EchoMobile

struct TalkTests {
  // The microphone open.
  private var open: Talk {
    var talk = Talk()
    talk.begin()
    talk.opened()
    return talk
  }

  @Test("the first end chosen stands, whatever is tapped after it")
  func choosesOnce() {
    var talk = open
    talk.choose(.typeAndReturn)
    talk.choose(.discard)
    #expect(talk.phase == .settling)
    #expect(talk.end == .typeAndReturn)
  }

  @Test("words read the same twice running stand, but for the last, which may be half a word, until they are read anew")
  func steadyWords() {
    var talk = open
    func hears(_ open: String, _ stands: String, settled: String = "") {
      talk.heard(settled: settled, open: open)
      #expect(talk.settled == stands)
      #expect(talk.settled + talk.open == settled + open)
    }
    hears("see you", "")
    hears("see you at thr", "see")
    hears("see you at three", "see you at")
    hears("sea at three then", "")
    hears(" then", "sea at three,", settled: "sea at three,")
  }

  @Test("the word at a letter as it shows is that word on the one line that goes, whatever stands round it")
  func wordOnTheLine() {
    var talk = open
    talk.heard(settled: " two  beds\nin", open: " the  hut")
    #expect(talk.words == "two beds in the hut")
    #expect([1, 6, 11, 19].map(talk.word(at:)) == [0..<3, 4..<8, 9..<11, 16..<19])
  }

  @Test("what was heard goes on one line, whatever breaks the speech engine put in it")
  func oneLine() {
    var talk = open
    talk.heard(settled: " open the\nreport.\n", open: "\tThen  close it ")
    #expect(talk.words == "open the report. Then close it")
  }
}
