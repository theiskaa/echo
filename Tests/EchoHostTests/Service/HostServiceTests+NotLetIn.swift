import EchoLink
import Testing

@testable import EchoHost

extension HostServiceTests {
  @Test("a probe over the tailnet is told apart from one on this network")
  func probeWay() {
    let tailnet = HostService.notLetIn(.closed, overTailnet: true)
    let network = HostService.notLetIn(.closed, overTailnet: false)
    #expect(tailnet == "A device left before it was let in, over Tailscale")
    #expect(network == "A device left before it was let in, on this network")
  }
}
