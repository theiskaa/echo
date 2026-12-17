import EchoFront
import EchoHost
import Foundation
import Testing

@testable import EchoApp

@MainActor
struct SharingPersonTests {
  @Test("no Mac is described while none uses this one")
  func nobody() {
    #expect(SharingPerson(HostState(), since: .now, looks: MacLooks()) == nil)
  }

  @Test("the Mac using this one is named as chosen for its key, else by its own name, with the time it came in")
  func named() {
    let since = Date(timeIntervalSinceReferenceDate: 0)
    let own = SharingPerson(.using(controls: true), since: since, looks: MacLooks())
    #expect(own?.name == "work")
    #expect(own?.since == since.formatted(date: .omitted, time: .shortened))
    #expect(SharingPerson(.using(controls: true), since: since, looks: HostState.renamed)?.name == "Desk")
  }

  @Test("seeing nothing comes before watching only, which comes only to a Mac allowed to control")
  func condition() {
    func condition(_ host: HostState) -> SharingPerson.Condition? {
      SharingPerson(host, since: .now, looks: MacLooks())?.condition
    }
    #expect(condition(.using(controls: true)) == .controlling)
    #expect(condition(.using(controls: false)) == .watching)
    #expect(condition(.using(controls: true, noControl: true)) == .watchingOnly)
    #expect(condition(.using(controls: false, noControl: true)) == .watching)
    #expect(condition(.using(controls: true, noPicture: true, noControl: true)) == .unseen)
    #expect(condition(.using(controls: false, noPicture: true)) == .unseen)
  }
}
