import EchoLink
import Testing

@testable import EchoMac

@MainActor
struct ProblemTests {
  @Test("Settings and the introduction say each problem in the sentence they said before it had a kind")
  func sentences() {
    #expect(Problem.link(.cantListen).description == LinkError.cantListen.description)
    #expect(Problem.reopenFailed.description == MenuWords.reopenFailed)
    #expect(Problem.pairAgain.description == LinkError.keyMoved.description)
    #expect(Problem.listLost.description == MenuWords.listLost)
  }
}
