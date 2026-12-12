import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import Testing

@testable import EchoMobile

@MainActor
struct HomeTapTests {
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
  private func tap(
    _ mac: ListedMac,
    opening: Bool = false,
    visiting: Bool = false,
    ended: Bool = false,
    hasPaired: Bool = true
  ) -> HomeTap {
    HomeTap.of(mac, opening: opening, ended: ended, visiting: visiting, hasPaired: hasPaired)
  }

  @Test("a Mac that can be opened opens on a tap, and says so with its word")
  func opens() {
    #expect(tap(studio) == .open)
    #expect(HomeTap.open.action == .open("Open"))
    var unanswered = studio
    unanswered.sharing = nil
    #expect(tap(unanswered) == .open)
    var otherKey = studio
    otherKey.otherKey = true
    #expect(tap(otherKey) == .check)
    #expect(HomeTap.check.action == .open("Check…"))
  }

  @Test("beside an open visit the word is Switch")
  func switches() {
    #expect(tap(studio, visiting: true) == .switchTo)
    #expect(HomeTap.switchTo.action == .open("Switch"))
  }

  @Test("a Mac that didn't answer leads to its page")
  func outOfReach() {
    var mac = studio
    mac.sharing = false
    #expect(mac.isOutOfReach)
    #expect(tap(mac) == .page)
    #expect(HomeTap.page.action == .page)
  }

  @Test("a Mac not sharing, or offline, leads to its page")
  func closed() {
    var notSharing = studio
    (notSharing.online, notSharing.sharing) = (true, false)
    #expect(tap(notSharing) == .page)
    var offline = studio
    (offline.online, offline.sharing) = (false, nil)
    #expect(tap(offline) == .page)
  }

  @Test("a Mac never paired leads to its page until this device has paired with one")
  func foundBeforeFirstPairing() {
    var found = studio
    found.pairedKey = nil
    #expect(tap(found, hasPaired: false) == .page)
  }

  @Test("a Mac never paired says Pair once this device has paired with one")
  func foundPairs() {
    var found = studio
    found.pairedKey = nil
    #expect(tap(found, hasPaired: true) == .pair)
    #expect(tap(found, visiting: true, hasPaired: true) == .pair)
    #expect(HomeTap.pair.action == .open("Pair"))
  }

  @Test("a Mac being opened shows a spinner, and one whose visit ended leads to how it ended")
  func visited() {
    #expect(tap(studio, opening: true) == .busy)
    #expect(HomeTap.busy.action == .busy)
    #expect(tap(studio, ended: true) == .ended)
    #expect(HomeTap.ended.action == .page)
  }
}
