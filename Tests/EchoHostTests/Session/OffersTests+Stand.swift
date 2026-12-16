import EchoLink
import EchoTestClock
import Foundation
import Testing

@testable import EchoHost

// An offer takes the place of the one standing only while it still goes, and is withdrawn only up to its own number.
extension OffersTests {
  @Test("a drag that no longer goes as it would stand leaves the offer standing, and a withdraw never reaches a newer")
  func standsOnlyWhileItGoes() async throws {
    let (_, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    defer { close() }
    let session = Self.made(host, fetches: HeldTransfers<Offered>(pause: ManualClock.never))
    let offers = Offers(for: session, HostSession.Wires(gate: InputGate(true)))
    let first = try #require(await offers.stand(drag: [URL(filePath: "/d/report.pdf")], while: { true }))
    #expect(await offers.stand(drag: [URL(filePath: "/d/notes")], while: { false }) == nil)
    #expect(await offers.standingID == first.id)
    await offers.withdraw(through: first.id - 1)
    #expect(await offers.standingID == first.id)
    await offers.withdraw(through: first.id)
    #expect(await offers.standingID == nil)
  }
}
