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

  // What a tap does on `mac`.
  private func tap(
    _ mac: ListedMac,
    opening: Bool = false,
    visiting: Bool = false,
    hasPaired: Bool = true
  ) -> HomeTap {
    HomeTap.of(mac, opening: opening, visiting: visiting, hasPaired: hasPaired)
  }

  @Test("a tap opens a paired Mac watching, also one that answered with another key, which the visit explains")
  func opens() {
    #expect(tap(studio) == .open)
    #expect(HomeTap.open.action == .open)
    var unanswered = studio
    unanswered.sharing = nil
    #expect(tap(unanswered) == .open)
    var otherKey = studio
    otherKey.otherKey = true
    #expect(tap(otherKey) == .open)
  }

  @Test("beside an open visit a tap switches to the Mac")
  func switches() {
    #expect(tap(studio, visiting: true) == .switchTo)
    #expect(HomeTap.switchTo.action == .switchTo("Switch"))
  }

  @Test("a tap tries a Mac away again: out of reach or offline")
  func away() {
    var outOfReach = studio
    outOfReach.sharing = false
    #expect(outOfReach.isOutOfReach)
    #expect(tap(outOfReach) == .open)
    var offline = studio
    (offline.online, offline.sharing) = (false, nil)
    #expect(tap(offline) == .open)
  }

  @Test("a tap on a Mac there but not sharing leads to its page, which says how to turn sharing on")
  func notSharing() {
    var notSharing = studio
    (notSharing.online, notSharing.sharing) = (true, false)
    #expect(tap(notSharing) == .page)
    #expect(HomeTap.page.action == .page)
  }

  @Test("a Mac found nearby says Pair: a tap leads to its page before this device's first pairing, and pairs after")
  func found() {
    var found = studio
    found.pairedKey = nil
    #expect(tap(found, hasPaired: false) == .nameFirst)
    #expect(HomeTap.nameFirst.action == .pair("Pair", opens: false))
    #expect(tap(found, hasPaired: true) == .pair)
    #expect(tap(found, visiting: true, hasPaired: true) == .pair)
    #expect(HomeTap.pair.action == .pair("Pair", opens: true))
  }

  @Test("a Mac being opened shows a spinner, and a tap shows the visit where it stands")
  func opening() {
    #expect(tap(studio, opening: true) == .busy)
    #expect(HomeTap.busy.action == .busy)
  }
}
