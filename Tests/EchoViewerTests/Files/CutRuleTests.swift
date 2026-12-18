import EchoLink
import EchoWire
import Testing

@testable import EchoViewer

struct CutRuleTests {
  private static func next(
    _ end: FileEnd,
    resumable: Bool = true,
    resuming: Bool = false,
    sessionEnding: Bool = false,
    mayHaveLanded: Bool = false
  ) -> CutRule.Next {
    CutRule.next(
      after: end,
      resumable: resumable,
      resuming: resuming,
      sessionEnding: sessionEnding,
      mayHaveLanded: mayHaveLanded
    )
  }

  @Test("a drop the link cut waits for the next session, to be taken up there")
  func cutKept() {
    #expect(Self.next(.cut, sessionEnding: true) == .keep(resuming: true))
  }

  @Test("a drop cut while its session stands is taken up at once there, and a resume cut there ends")
  func cutOnce() {
    #expect(Self.next(.cut) == .resumeNow)
    #expect(Self.next(.cut, resuming: true) == .end(.dropped))
  }

  @Test("a resume the link cut before the other Mac answered waits for the next session, to be taken up there")
  func resumeCut() {
    #expect(Self.next(.dropped, resuming: true, sessionEnding: true) == .keep(resuming: true))
    #expect(Self.next(.notOpened, resuming: true, sessionEnding: true) == .keep(resuming: true))
  }

  @Test("a stream that doesn't open while the session stands ends the transfer so")
  func notOpened() {
    #expect(Self.next(.notOpened, resuming: true) == .end(.notOpened))
  }

  @Test("a drop the other Mac says it no longer holds goes again from the start")
  func notHeld() {
    #expect(Self.next(.refused(.gone), resuming: true) == .sendAgain)
    #expect(Self.next(.refused(.gone), resuming: true, sessionEnding: true) == .keep(resuming: false))
  }

  @Test("a drop that may have landed is never sent from the start when the other Mac no longer holds it")
  func mayHaveLandedNotSentAgain() {
    for sessionEnding in [false, true] {
      let next = Self.next(.refused(.gone), resuming: true, sessionEnding: sessionEnding, mayHaveLanded: true)
      #expect(next == .end(.unanswered))
    }
  }

  @Test("a drop that may have landed whose taking up couldn't open ends unconfirmed, never as not sent")
  func mayHaveLandedNotOpened() {
    #expect(Self.next(.notOpened, resuming: true, mayHaveLanded: true) == .end(.unanswered))
  }

  @Test("a drop that may have landed may no longer once taking it up was cut short, as the other Mac held it unplaced")
  func heldUnplaced() {
    #expect(!CutRule.mayHaveLanded(after: .cut, resuming: true, before: true))
    #expect(CutRule.mayHaveLanded(after: .dropped, resuming: true, before: true))
    #expect(CutRule.mayHaveLanded(after: .unanswered, resuming: true, before: false))
  }

  @Test("a drop whose resume met no answer is kept to be taken up again, never sent again while it may still be placed")
  func resumeUnanswered() {
    #expect(Self.next(.dropped, resuming: true) == .keep(resuming: true))
  }

  @Test("a drop the session ended before the other Mac took it waits, and goes from the start then")
  func notTaken() {
    #expect(Self.next(.dropped, sessionEnding: true) == .keep(resuming: false))
    #expect(Self.next(.notOpened, sessionEnding: true) == .keep(resuming: false))
    #expect(Self.next(.dropped) == .end(.dropped))
  }

  @Test("a paste is never kept: cut, it ends as dropped")
  func pasteNeverKept() {
    #expect(Self.next(.cut, resumable: false, sessionEnding: true) == .end(.dropped))
    #expect(Self.next(.dropped, resumable: false, sessionEnding: true) == .end(.dropped))
  }

  @Test("a resume the other Mac never answered once it had all of it ends unconfirmed on a session that stands")
  func resumeUnansweredEnds() {
    #expect(Self.next(.unanswered, resuming: true) == .end(.unanswered))
  }

  @Test("a drop the other Mac never answered once it had all of it is taken up as one cut, and a paste ends so")
  func unanswered() {
    #expect(Self.next(.unanswered) == .resumeNow)
    #expect(Self.next(.unanswered, sessionEnding: true) == .keep(resuming: true))
    #expect(Self.next(.unanswered, resumable: false) == .end(.unanswered))
  }

  @Test("a drop that landed, failed or was refused for any other reason is over")
  func over() {
    let landing = FileLanding(outcome: .saved, name: "a")
    for end in [FileEnd.landed(landing), .failed(.cancelled), .refused(.noRoom)] {
      #expect(Self.next(end, resuming: true, sessionEnding: true) == .end(end))
    }
  }
}
