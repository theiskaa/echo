import EchoHost
import EchoUI
import Testing

@testable import EchoMac

@MainActor
struct BannerShowingTests {
  private let connected = BannerState(title: "work is connected", detail: "Watching since 10:00", stop: "Stop")

  @Test("a session that began while this Mac was locked shows its banner when the Mac unlocks")
  func beganLocked() {
    var showing = BannerShowing()
    _ = showing.comesUp(connected, lock: .locked)
    let comesUp = showing.comesUp(connected, lock: .unlocked)
    #expect(comesUp)
  }

  @Test("a session that began while another account was in front shows its banner when this account comes back")
  func beganBehindAnotherAccount() {
    var showing = BannerShowing()
    _ = showing.comesUp(connected, lock: .away)
    let comesUp = showing.comesUp(connected, lock: .unlocked)
    #expect(comesUp)
  }

  @Test("a banner seen here isn't brought up again as another account comes in front and goes, or as this Mac locks")
  func seen() {
    var showing = BannerShowing()
    _ = showing.comesUp(connected, lock: .unlocked)
    for lock in [ScreenLock.unlocked, .away, .unlocked, .locked] {
      let comesUp = showing.comesUp(connected, lock: lock)
      #expect(!comesUp)
    }
  }

  @Test("a banner seen before this Mac was locked comes up again as it unlocks with the Mac still connected")
  func lockedSince() {
    var showing = BannerShowing()
    _ = showing.comesUp(connected, lock: .unlocked)
    _ = showing.comesUp(connected, lock: .locked)
    let comesUp = showing.comesUp(connected, lock: .unlocked)
    #expect(comesUp)
  }

  @Test("the banner comes up once as this Mac unlocks, and not again at the next change that leaves its words alone")
  func onceAfterUnlock() {
    var showing = BannerShowing()
    _ = showing.comesUp(connected, lock: .locked)
    _ = showing.comesUp(connected, lock: .unlocked)
    let comesUp = showing.comesUp(connected, lock: .unlocked)
    #expect(!comesUp)
  }

  @Test("a Mac that leaves and comes back brings the banner up again, though it says the same words")
  func comesBack() {
    var showing = BannerShowing()
    _ = showing.comesUp(connected, lock: .unlocked)
    _ = showing.comesUp(nil, lock: .unlocked)
    let comesUp = showing.comesUp(connected, lock: .unlocked)
    #expect(comesUp)
  }

  @Test("a banner that had no screen to go on comes up once there is one, though nothing it says changed")
  func noScreen() {
    var showing = BannerShowing()
    _ = showing.comesUp(connected, lock: .unlocked)
    showing.hadNoScreen()
    let comesUp = showing.comesUp(connected, lock: .unlocked)
    #expect(comesUp)
  }
}
