import SwiftUI
import Testing

@testable import EchoUI

struct StageStandTests {
  // A phone held sideways, as an iPhone 17 Pro's screen is, its safe area at both short ends and over the home
  // indicator.
  private static let sideways = CGSize(width: 874, height: 402)
  private static let sidewaysInsets = EdgeInsets(top: 0, leading: 62, bottom: 21, trailing: 62)
  // The same phone upright.
  private static let upright = CGSize(width: 402, height: 874)
  private static let uprightInsets = EdgeInsets(top: 62, leading: 0, bottom: 34, trailing: 0)
  // An iPad Air in landscape.
  private static let tablet = CGSize(width: 1180, height: 820)
  private static let tabletInsets = EdgeInsets(top: 24, leading: 0, bottom: 20, trailing: 0)
  // A folded iPhone Duo on its side.
  private static let folded = CGSize(width: 678, height: 466)
  private let key = KeyRowLayout.key
  private let row = KeyRowFit.height(key: KeyRowLayout.key)
  // A MacBook's display.
  private let display = CGSize(width: 3024, height: 1964)

  private func stand(
    _ page: CGSize,
    _ insets: EdgeInsets,
    reserved: [CGRect] = [],
    leftHanded: Bool = false
  ) -> StageStand? {
    StageStand.rail(page: page, insets: insets, reserved: reserved, key: key, row: row, leftHanded: leftHanded)
  }

  @Test("a phone held sideways stands the picture between two rails, each in the safe area, the keys' on the left")
  func sidewaysRails() throws {
    let stand = try #require(stand(Self.sideways, Self.sidewaysInsets))
    #expect(stand.side == .leading)
    #expect(stand.rail.minX == 62)
    #expect(stand.tools.maxX == Self.sideways.width - 62)
    #expect(stand.rail.width == RailLayout.width(key: key))
    #expect(stand.tools.width == stand.rail.width)
    #expect(stand.picture.minX == stand.rail.maxX + RailLayout.gap)
    #expect(stand.picture.maxX == stand.tools.minX - RailLayout.gap)
    #expect(stand.picture.minY == 0)
    #expect(stand.picture.height == Self.sideways.height)
  }

  @Test("the picture stands in the page's middle, the rails and their gaps 112 points, a MacBook's as tall as the page")
  func pictureCentred() throws {
    let stand = try #require(stand(Self.sideways, Self.sidewaysInsets))
    #expect(stand.picture.midX == Self.sideways.width / 2)
    #expect(stand.rails.width - stand.picture.width == 112)
    #expect(stand.rails == CGRect(x: 62, y: RailLayout.inset, width: 750, height: 402 - RailLayout.inset * 2))
    #expect(PictureFit.frame(display: display, in: stand.picture.size).height == Self.sideways.height)
  }

  @Test("each rail's top and foot stand inside the page, clear of its edges")
  func railHeight() throws {
    let stand = try #require(stand(Self.sideways, Self.sidewaysInsets))
    for rail in [stand.rail, stand.tools] {
      #expect(rail.minY == RailLayout.inset)
      #expect(rail.maxY == Self.sideways.height - RailLayout.inset)
    }
  }

  @Test("both rails end over a camera low at one side, as far from it as they begin under one at the page's top")
  func cameraLow() throws {
    // The hole and the corner reserved round it, as iOS 27.2 has them either way the phone is turned.
    let low = [CGRect(x: 612, y: 400, width: 37, height: 37), CGRect(x: 594, y: 384, width: 84, height: 82)]
    let high = [CGRect(x: 29, y: 29, width: 37, height: 37), CGRect(x: 0, y: 0, width: 84, height: 82)]
    let highInsets = EdgeInsets(top: 82, leading: 0, bottom: 34, trailing: 0)
    let over = try #require(stand(Self.folded, EdgeInsets(top: 0, leading: 0, bottom: 82, trailing: 0), reserved: low))
    let under = try #require(stand(Self.folded, highInsets, reserved: high))
    for rail in [over.rail, over.tools] {
      #expect(rail.minY == RailLayout.inset)
      #expect(rail.maxY == 384)
    }
    #expect(over.rails.height == under.rails.height)
    #expect(over.picture == under.picture)
    // At the top the safe area holds it.
    #expect(under == stand(Self.folded, highInsets))
  }

  @Test("a place reserved low between the rails, or beside one where the safe area holds it, moves neither")
  func reservedElsewhere() {
    let still = stand(Self.sideways, Self.sidewaysInsets)
    for x in [14, 420] as [CGFloat] {
      let place = CGRect(x: x, y: 220, width: 37, height: 126)
      #expect(stand(Self.sideways, Self.sidewaysInsets, reserved: [place]) == still)
    }
  }

  @Test("on a page with no safe area at its sides the rails stand clear of them, as of its top and foot")
  func noSideInsets() throws {
    let page = CGSize(width: 667, height: 375)
    let stand = try #require(stand(page, EdgeInsets()))
    #expect(stand.rail.minX == RailLayout.inset)
    #expect(stand.tools.maxX == page.width - RailLayout.inset)
    #expect(stand.picture.midX == page.width / 2)
  }

  @Test("Left Hand swaps the rails, the keys' on the right, and moves nothing of the picture")
  func leftHand() throws {
    let right = try #require(stand(Self.sideways, Self.sidewaysInsets))
    let left = try #require(stand(Self.sideways, Self.sidewaysInsets, leftHanded: true))
    #expect(left.side == .trailing)
    #expect(left.rail == right.tools)
    #expect(left.tools == right.rail)
    #expect(left.picture == right.picture)
  }

  @Test("sideways the rails give a MacBook's picture more than twice the area the bar and the row leave it")
  func gains() throws {
    let stand = try #require(stand(Self.sideways, Self.sidewaysInsets))
    let beside = PictureFit.frame(display: display, in: stand.picture.size)
    let under = PictureFit.frame(
      display: display,
      in: CGSize(width: 874 - 62 * 2, height: 402 - RailLayout.barReach - row - PictureRoom.gap - 21)
    )
    #expect(beside.width * beside.height > under.width * under.height * 2)
    #expect(beside.height >= 390)
  }

  @Test("an upright phone keeps the bar and the row, as the rails would shrink its picture")
  func upright() {
    #expect(stand(Self.upright, Self.uprightInsets) == nil)
  }

  @Test("an iPad keeps the bar and the row, as the rails give its picture too little more")
  func iPad() {
    #expect(stand(Self.tablet, Self.tabletInsets) == nil)
    #expect(stand(CGSize(width: 860, height: 820), Self.tabletInsets) == nil)
  }

  @Test("an iPad mini on its side keeps them too: the bar's reach holds the status bar, which counts once")
  func iPadMini() {
    #expect(stand(CGSize(width: 1133, height: 744), Self.tabletInsets) == nil)
  }

  @Test("an iPhone Duo open on its side has the bar from a visit's start, before the status bar hides and after")
  func openDuo() {
    for top in [82, 0] as [CGFloat] {
      let insets = EdgeInsets(top: top, leading: 0, bottom: 21, trailing: 0)
      #expect(stand(CGSize(width: 951, height: 669), insets) == nil)
    }
  }

  @Test("the files card's place, which the keys' tip keeps clear of, is at the foot of the picture as it shows")
  func filesTop() throws {
    let stand = try #require(stand(Self.sideways, Self.sidewaysInsets))
    let wide = CGSize(width: 3440, height: 1440)
    let foot = PictureFit.frame(display: wide, in: stand.picture.size, top: true).maxY
    let place = CornerCardLayout.inset + CornerCardLayout.padRoom + RailLayout.inset
    #expect(stand.filesTop(display: wide, rests: true, key: key) == foot - place)
    #expect(stand.filesTop(display: wide, rests: false, key: key) == Self.sideways.height - place)
  }

  @Test("a page as yet unmeasured keeps the bar and the row")
  func unmeasured() {
    #expect(stand(.zero, EdgeInsets()) == nil)
  }

  @Test("at the largest text the rails grow with their keys, and still stand sideways")
  func largeText() throws {
    let stand = try #require(
      StageStand.rail(
        page: Self.sideways,
        insets: Self.sidewaysInsets,
        key: KeyRowLayout.keyMost,
        row: KeyRowFit.height(key: KeyRowLayout.keyMost),
        leftHanded: false
      )
    )
    #expect(stand.rail.width == RailLayout.width(key: KeyRowLayout.keyMost))
    #expect(stand.rail.width > RailLayout.width(key: KeyRowLayout.key))
  }
}
