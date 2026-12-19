import Network
import Testing

@testable import EchoLink

struct NearbyLookTests {
  private let policyDenied = NetworkBrowser<Bonjour>.State.waiting(
    .dns(DNSServiceErrorType(kDNSServiceErr_PolicyDenied))
  )

  @Test("a browse held by Local Network on a later look is refused")
  func laterLookRefused() {
    let later = NearbyLook.Browse.starting.after(policyDenied, at: .milliseconds(40), isFirst: false)
    let first = NearbyLook.Browse.starting.after(policyDenied, at: .milliseconds(40), isFirst: true)
    #expect(later == .refused)
    #expect(first == .held)
  }

  @Test("a browse is under way from the first time it is ready")
  func underWay() {
    let browse = NearbyLook.Browse.starting
      .after(.ready, at: .milliseconds(400), isFirst: false)
      .after(.ready, at: .milliseconds(900), isFirst: false)
      .after(.cancelled, at: .milliseconds(1900), isFirst: false)
    #expect(browse == .underWay(after: .milliseconds(400)))
  }
}
