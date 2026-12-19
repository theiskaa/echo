import Network
import Testing

@testable import EchoLink

struct ProbeAnswerTests {
  @Test("a probe left waiting by Local Network answers refused by Local Network")
  func localNetwork() {
    let answer = ProbeAnswer.unanswered(
      by: .unreachable("friend.local"),
      at: "friend.local",
      waitingOn: .posix(.ENETUNREACH),
      reason: .localNetworkDenied,
      over: [.wifi]
    )
    #expect(answer == .localNetworkRefused)
  }

  @Test("a probe with no answer says whether it was turned away, heard nothing, found no such name, or can't tell")
  func whyNoAnswer() {
    func answer(_ error: LinkError, _ trouble: NWError?) -> ProbeAnswer {
      ProbeAnswer.unanswered(by: error, at: "friend.local", waitingOn: trouble, reason: nil, over: [.wifi])
    }
    let notFound = NWError.dns(DNSServiceErrorType(kDNSServiceErr_NoSuchRecord))
    #expect(answer(.unreachable("friend"), .posix(.ECONNREFUSED)) == .refused)
    #expect(answer(.closed, .posix(.ECONNREFUSED)) == .refused)
    #expect(answer(.closed, .posix(.ETIMEDOUT)) == .noAnswer)
    #expect(answer(.closed, nil) == .cantTell)
    #expect(answer(.closed, .posix(.ENETDOWN)) == .cantTell)
    #expect(ProbeAnswer.cantTell.said == "can't tell")
    #expect(answer(.unreachable("friend"), nil) == .noAnswer)
    #expect(answer(.unreachable("friend"), .posix(.ETIMEDOUT)) == .noAnswer)
    #expect(answer(.unreachable("friend"), notFound) == .nameNotFound)
    #expect(answer(.otherKey("friend"), nil) == .otherKey)
  }

  @Test("a tailnet address nobody answered at with no tunnel shown answers Tailscale off, as a dial judges it")
  func tailscaleOff() {
    let off = ProbeAnswer.unanswered(
      by: .unreachable("work"),
      at: "100.101.102.103",
      waitingOn: nil,
      reason: nil,
      over: [.wifi]
    )
    let unread = ProbeAnswer.unanswered(
      by: .unreachable("work"),
      at: "100.101.102.103",
      waitingOn: nil,
      reason: nil,
      over: nil
    )
    #expect(off == .tailscaleOff)
    #expect(unread == .noAnswer)
  }
}
