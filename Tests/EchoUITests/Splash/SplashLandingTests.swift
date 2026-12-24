import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct SplashLandingTests {
  private let window = CGRect(x: 0, y: 0, width: 860, height: 608)

  private func dot(_ x: CGFloat, _ y: CGFloat) -> SplashLanding {
    SplashLanding(kind: .live, disc: CGRect(x: x, y: y, width: 6, height: 6))
  }

  private func mark(_ x: CGFloat, _ y: CGFloat) -> SplashLanding {
    SplashLanding(kind: .label, disc: CGRect(x: x, y: y, width: 50, height: 50))
  }

  // What is taken as the ring opens over the discs offered.
  private func taken(of offers: [SplashLanding]) -> SplashLanding? {
    let landings = SplashLandings()
    for (view, offer) in offers.enumerated() {
      landings.offer(offer, by: view)
    }
    landings.open(in: window)
    return landings.landing
  }

  @Test("a page's mark is taken before a live Mac's dot, wherever the two stand")
  func markFirst() {
    #expect(taken(of: [dot(57, 100), mark(400, 300)]) == mark(400, 300))
  }

  @Test("of several live Macs' dots the topmost is taken")
  func topmostDot() {
    #expect(taken(of: [dot(57, 300), dot(57, 157), dot(57, 220)]) == dot(57, 157))
  }

  @Test("a disc not whole in the window isn't taken, whatever it is")
  func outsideTheWindow() {
    #expect(taken(of: [mark(400, -20), dot(57, 605), dot(57, 220)]) == dot(57, 220))
    #expect(taken(of: [mark(840, 300), dot(-3, 220)]) == nil)
  }

  @Test("a disc that can be seen no longer as the ring opens isn't taken")
  func outOfSight() {
    let landings = SplashLandings()
    landings.offer(mark(400, 300), by: "mark")
    landings.offer(nil, by: "mark")
    landings.open(in: window)
    #expect(landings.landing == nil)
  }

  @Test("a disc that comes once the ring has opened is ignored, and the one taken is followed as it moves")
  func chosenOnce() {
    let landings = SplashLandings()
    landings.offer(dot(57, 220), by: "Office")
    landings.open(in: window)
    landings.offer(mark(400, 300), by: "mark")
    landings.offer(dot(57, 157), by: "Studio")
    landings.offer(dot(57, 260), by: "Office")
    landings.open(in: window)
    #expect(landings.landing == dot(57, 260))
    #expect(landings.hides("Office"))
    #expect(!landings.hides("Studio"))
  }

  @Test("the disc taken that goes is gone for good, its last place kept, and shows itself should it come back")
  func goneForGood() {
    let landings = SplashLandings()
    landings.offer(dot(57, 220), by: "Office")
    landings.open(in: window)
    landings.offer(nil, by: "Office")
    landings.offer(dot(57, 157), by: "Office")
    #expect(landings.isGone)
    #expect(landings.landing == dot(57, 220))
    #expect(!landings.hides("Office"))
  }

  @Test("the page's own disc is unseen only from the ring's opening until the splash's is there")
  func ownDiscUnseen() {
    let landings = SplashLandings()
    landings.offer(mark(400, 300), by: "mark")
    #expect(!landings.hides("mark"))
    landings.open(in: window)
    #expect(landings.hides("mark"))
    landings.land()
    #expect(!landings.hides("mark"))
    #expect(landings.landing == mark(400, 300))
  }

  @Test("the disc rides to a dot far out in the window, and flies straight to a page's mark near its middle")
  func ridesFarOut() {
    let everyday = SplashLandings()
    everyday.offer(dot(57, 157), by: "Studio")
    everyday.open(in: window)
    #expect(everyday.rides)
    let first = SplashLandings()
    first.offer(mark(392, 164), by: "mark")
    first.open(in: window)
    #expect(!first.rides)
  }

  @Test("the page can be seen once the ring has opened, and from the start where no splash plays")
  func pageSeen() {
    let landings: SplashLandings? = SplashLandings()
    #expect(!landings.haveOpened)
    landings?.open(in: nil)
    #expect(landings.haveOpened)
    let noSplash: SplashLandings? = nil
    #expect(noSplash.haveOpened)
  }

  @Test("a mark's disc is where the mark draws it: a first page's on a Mac and on an iPhone, by the settled landings")
  func discOfAMark() {
    let mac = EchoLayout.disc(in: CGRect(x: 372, y: 132, width: 116, height: 116))
    #expect(abs(mac.midX - 417.24) < 0.001 && abs(mac.midY - 190) < 0.001 && abs(mac.width / 2 - 25.52) < 0.001)
    let phone = EchoLayout.disc(in: CGRect(x: 126, y: 211, width: 150, height: 150))
    #expect(abs(phone.midX - 184.5) < 0.001 && abs(phone.midY - 286) < 0.001 && abs(phone.width / 2 - 33) < 0.001)
  }
}
