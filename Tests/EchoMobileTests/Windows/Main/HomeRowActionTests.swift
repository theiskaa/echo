import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import Testing

@testable import EchoMobile

@MainActor
struct HomeRowActionTests {
  // Studio, paired and sharing.
  private var studio: ListedMac {
    var mac = ListedMac(
      id: "Studio.local",
      name: "Studio",
      address: "Studio.local",
      online: nil,
      sharing: true,
      otherKey: false
    )
    mac.pairedKey = KeyHash.sample("Studio")
    return mac
  }

  // What a tap does on `mac`'s row.
  private func action(
    _ mac: ListedMac,
    opening: String? = nil,
    visiting: String? = nil,
    ended: Bool = false,
    hasPaired: Bool = true
  ) -> HomeRowAction {
    let row = MacRowPresenter.row(mac, look: MacLook(), opening: opening, visiting: visiting)
    return HomeRowAction.of(mac, row: row, ended: ended, hasPaired: hasPaired)
  }

  @Test("a Mac that can be opened opens on a tap, and says so with its word")
  func opens() {
    #expect(action(studio) == .open("Open"))
    var unanswered = studio
    unanswered.sharing = nil
    #expect(action(unanswered) == .open("Open"))
    var otherKey = studio
    otherKey.otherKey = true
    #expect(action(otherKey) == .open("Check…"))
  }

  @Test("beside an open visit the word is Switch")
  func switches() {
    #expect(action(studio, visiting: "Work.local") == .open("Switch"))
  }

  @Test("a Mac that didn't answer leads to its page")
  func outOfReach() {
    var mac = studio
    mac.sharing = false
    #expect(mac.isOutOfReach)
    #expect(action(mac) == .page)
  }

  @Test("a Mac not sharing, or offline, leads to its page")
  func closed() {
    var notSharing = studio
    (notSharing.online, notSharing.sharing) = (true, false)
    #expect(action(notSharing) == .page)
    var offline = studio
    (offline.online, offline.sharing) = (false, nil)
    #expect(action(offline) == .page)
  }

  @Test("a Mac never paired leads to its page until this device has paired with one")
  func foundBeforeFirstPairing() {
    var found = studio
    found.pairedKey = nil
    #expect(action(found, hasPaired: false) == .page)
  }

  @Test("a Mac never paired says Pair once this device has paired with one")
  func foundPairs() {
    var found = studio
    found.pairedKey = nil
    #expect(action(found, hasPaired: true) == .open("Pair"))
    #expect(action(found, visiting: "Work.local", hasPaired: true) == .open("Pair"))
  }

  @Test("a Mac being opened shows a spinner, and one whose visit ended leads to how it ended")
  func visited() {
    #expect(action(studio, opening: studio.id) == .busy)
    #expect(action(studio, ended: true) == .page)
  }
}
