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
  private let key = KeyRowLayout.key
  private let row = KeyRowFit.height(key: KeyRowLayout.key)
  // A MacBook's display.
  private let display = CGSize(width: 3024, height: 1964)

  private func stand(
    _ page: CGSize,
    _ insets: EdgeInsets,
    leftHanded: Bool = false,
    toEdge: Bool = false
  ) -> StageStand? {
    StageStand.rail(page: page, insets: insets, key: key, row: row, leftHanded: leftHanded, toEdge: toEdge)
  }

  @Test("a phone held sideways puts the rail on the left, in its safe area, and the picture's room at the full height")
  func sidewaysRail() throws {
    let stand = try #require(stand(Self.sideways, Self.sidewaysInsets))
    #expect(stand.side == .leading)
    #expect(stand.rail.minX == 62)
    #expect(stand.rail.width == RailLayout.width(key: key))
    #expect(stand.picture.minX == stand.rail.maxX + RailLayout.gap)
    #expect(stand.picture.maxX == Self.sideways.width - 62)
    #expect(stand.picture.minY == 0)
    #expect(stand.picture.height == Self.sideways.height)
  }

  @Test("the rail's top and foot stand inside the page, clear of its edges")
  func railHeight() throws {
    let stand = try #require(stand(Self.sideways, Self.sidewaysInsets))
    #expect(stand.rail.minY == RailLayout.inset)
    #expect(stand.rail.maxY == Self.sideways.height - RailLayout.inset)
  }

  @Test("Left Hand puts the rail on the right and the picture on the left")
  func leftHand() throws {
    let stand = try #require(stand(Self.sideways, Self.sidewaysInsets, leftHanded: true))
    #expect(stand.side == .trailing)
    #expect(stand.rail.maxX == Self.sideways.width - 62)
    #expect(stand.picture.minX == 62)
    #expect(stand.picture.maxX == stand.rail.minX - RailLayout.gap)
  }

  @Test("asked to, the picture's room runs to the page's outer edge, on either side")
  func toEdge() throws {
    let right = try #require(stand(Self.sideways, Self.sidewaysInsets, toEdge: true))
    #expect(right.picture.maxX == Self.sideways.width)
    #expect(right.picture.minX == right.rail.maxX + RailLayout.gap)
    let left = try #require(stand(Self.sideways, Self.sidewaysInsets, leftHanded: true, toEdge: true))
    #expect(left.picture.minX == 0)
    #expect(left.picture.maxX == left.rail.minX - RailLayout.gap)
  }

  @Test("sideways the rail gives a MacBook's picture more than twice the area the bar and the row leave it")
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

  @Test("an upright phone keeps the bar and the row, as the rail would shrink its picture")
  func upright() {
    #expect(stand(Self.upright, Self.uprightInsets) == nil)
  }

  @Test("an iPad keeps the bar and the row, as the rail gives its picture too little more")
  func iPad() {
    #expect(stand(Self.tablet, Self.tabletInsets) == nil)
    #expect(stand(CGSize(width: 860, height: 820), Self.tabletInsets) == nil)
  }

  @Test("a page as yet unmeasured keeps the bar and the row")
  func unmeasured() {
    #expect(stand(.zero, EdgeInsets()) == nil)
  }

  @Test("at the largest text the rail grows with its keys, and still stands sideways")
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
