import EchoLink
import Testing

@testable import EchoHost

extension HostServiceTests {
  @Test("a probe over the tailnet is told apart from one on this network, and one whose way wasn't read says so")
  func probeWay() {
    let tailnet = HostService.notLetIn(.closed, overTailnet: true)
    let network = HostService.notLetIn(.closed, overTailnet: false)
    #expect(tailnet == "A device left before it was let in, over Tailscale")
    #expect(network == "A device left before it was let in, on this network")
    let unread = HostService.notLetIn(.closed, overTailnet: nil)
    #expect(unread == "A device left before it was let in, a way it can't tell")
    // A link whose path gave no address yet is one whose way can't be told.
    #expect(LinkTally().isOverTailnet == nil)
  }
}
