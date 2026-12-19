import Network
import Testing

@testable import EchoLink

struct NearbyListeningTests {
  @Test("a browse under way at once listens its usual moment and no more")
  func underWayAtOnce() {
    var listening = NearbyListening(isFirst: true)
    listening.browse(waits: false, at: .milliseconds(80))
    #expect(listening.end(at: .milliseconds(80)) == NearbyListening.moment)
    #expect(listening.end(at: NearbyListening.moment) == NearbyListening.moment)
  }

  @Test("a browse that waits on Local Network's answer listens its usual moment once it is under way")
  func waitsOnTheAnswer() {
    var listening = NearbyListening(isFirst: true)
    listening.browse(waits: false, at: .milliseconds(80))
    listening.browse(waits: true, at: .milliseconds(900))
    #expect(listening.end(at: NearbyListening.moment) > NearbyListening.moment)
    listening.browse(waits: false, at: .seconds(10))
    #expect(listening.end(at: .seconds(10)) == .seconds(10) + NearbyListening.moment)
  }

  @Test("after the first look since launch, a browse Local Network holds listens only its usual moment")
  func laterLooksDontWait() {
    var listening = NearbyListening(isFirst: false)
    listening.browse(waits: true, at: .milliseconds(80))
    #expect(listening.end(at: .milliseconds(80)) == NearbyListening.moment)
  }

  @Test("a browse that never gets under way ends at the bound")
  func endsAtTheBound() {
    var listening = NearbyListening(isFirst: true)
    listening.browse(waits: true, at: .zero)
    #expect(listening.end(at: NearbyListening.bound - .milliseconds(1)) == NearbyListening.bound)
    #expect(listening.end(at: NearbyListening.bound) == NearbyListening.bound)
  }

  @Test("the look's end is read again as it comes, so a browse under way meanwhile listens its usual moment")
  func readsTheEndAgain() async {
    var listening = NearbyListening(isFirst: true)
    listening.browse(waits: true, at: .milliseconds(900))
    var now = Duration.seconds(1)
    await NearbyListening.wait(
      end: { listening.end(at: $0) },
      now: { now },
      pause: { wake in
        if now < .seconds(3), wake > .seconds(3) {
          listening.browse(waits: false, at: .seconds(3))
        }
        now = wake
      }
    )
    #expect(now == .seconds(3) + NearbyListening.moment)
  }

  @Test("a look stopped ends at once")
  func stoppedEndsAtOnce() async {
    var pauses = 0
    await NearbyListening.wait(
      end: { _ in NearbyListening.bound },
      now: { .zero },
      pause: { _ in
        pauses += 1
        throw CancellationError()
      }
    )
    #expect(pauses == 1)
  }

  @Test("a browse waits while it hasn't started or the local network's policy holds it, and not on a network down")
  func whatWaits() {
    let policy = NWError.dns(DNSServiceErrorType(kDNSServiceErr_PolicyDenied))
    #expect(NearbyListening.waits(in: .setup))
    #expect(NearbyListening.waits(in: .waiting(policy)))
    #expect(!NearbyListening.waits(in: .ready))
    #expect(!NearbyListening.waits(in: .waiting(.posix(.ENETDOWN))))
    #expect(!NearbyListening.waits(in: .failed(policy)))
  }
}
