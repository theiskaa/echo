import CoreGraphics
import SwiftUI
import Testing

@testable import EchoUI

struct KeyRowLayoutPopupTests {
  @Test("the panel of commands keeps to the room under a fold, unless it stands over it or has too little there")
  func panelUnderFold() {
    #expect(KeyRowLayout.panelRoom(700, underFold: 300, crease: .zero) == 300)
    #expect(KeyRowLayout.panelRoom(400, underFold: 20, crease: 40) == 360)
    #expect(KeyRowLayout.panelRoom(700, underFold: 20, crease: .zero) == 700)
    #expect(KeyRowLayout.panelRoom(700, underFold: .infinity, crease: .zero) == 700)
  }

  @Test("over a row right under a fold the arrows' dial stands over the fold too")
  func dialOverFold() {
    let key = CGRect(x: 180, y: 0, width: 48, height: 48)
    let flat = KeyRowLayout.dialPlace(over: key, row: 400, above: 420)
    let folded = KeyRowLayout.dialPlace(over: key, row: 400, above: 420, crease: 48)
    #expect(folded.point.y == flat.point.y - 48)
    #expect(folded.side == flat.side)
  }

  private func key(at x: CGFloat) -> CGRect {
    CGRect(x: x, y: 0, width: 40, height: 40)
  }

  @Test("a callout stands centred over a key in the row's middle")
  func centred() {
    let stand = KeyRowLayout.popupStand(over: key(at: 180), row: 400)
    #expect(stand.alignment == .bottom)
    #expect(stand.x == 200)
  }

  @Test("near an end of the row a callout lines up with its key's outer side, so it stays on the screen")
  func ends() {
    let leading = KeyRowLayout.popupStand(over: key(at: 8), row: 400)
    #expect(leading.alignment == .bottomLeading)
    #expect(leading.x == 8)
    let trailing = KeyRowLayout.popupStand(over: key(at: 352), row: 400)
    #expect(trailing.alignment == .bottomTrailing)
    #expect(trailing.x == 392)
  }

  @Test("a row not laid out yet stands its callout by the leading side, not centred on a share of nothing")
  func notLaidOut() {
    let stand = KeyRowLayout.popupStand(over: .zero, row: .zero)
    #expect(stand.alignment == .bottomLeading)
  }

  @Test("the dial stands centred over its key at its full size where the room above holds it, clear of the thumb")
  func dialOver() {
    let place = KeyRowLayout.dialPlace(over: key(at: 300), row: 400, above: 400)
    #expect(place.side == 40 * KeyRowLayout.dialScale)
    #expect(place.alignment == .bottom)
    #expect(place.point == CGPoint(x: 320, y: -KeyRowLayout.dialLift))
  }

  @Test("over a key at an end of the row the dial stays inside the row")
  func dialInside() {
    for x in [CGFloat(0), 360] {
      let place = KeyRowLayout.dialPlace(over: key(at: x), row: 400, above: 400)
      #expect(place.point.x - place.side / 2 >= KeyRowLayout.dialMargin)
      #expect(place.point.x + place.side / 2 <= 400 - KeyRowLayout.dialMargin)
    }
  }

  @Test("on a rail the dial stands beside its key toward the picture, over none of the keys above and under it")
  func dialOnRail() {
    let room: CGFloat = 800
    for x in [CGFloat(4), 756] {
      let place = KeyRowLayout.dialPlace(over: key(at: x), row: room, above: 200, onRail: true)
      let trailing = x > room / 2
      #expect(place.alignment == (trailing ? .trailing : .leading))
      #expect(place.point == CGPoint(x: trailing ? x - KeyRowLayout.dialLift : x + 40 + KeyRowLayout.dialLift, y: 20))
      #expect(place.side == 40 * KeyRowLayout.dialScale)
    }
  }

  @Test("where the room above is short the dial shrinks to stay inside the window, and beside its key when it can't")
  func dialFits() {
    let short = 40 * KeyRowLayout.dialLeastScale + KeyRowLayout.dialLift + KeyRowLayout.dialMargin + 5
    let smaller = KeyRowLayout.dialPlace(over: key(at: 352), row: 400, above: short)
    #expect(smaller.side < 40 * KeyRowLayout.dialScale)
    #expect(smaller.side + KeyRowLayout.dialLift <= short - KeyRowLayout.dialMargin)
    let beside = KeyRowLayout.dialPlace(over: key(at: 352), row: 400, above: 50)
    #expect(beside.alignment == .bottomTrailing)
    #expect(beside.point.x < 352)
    #expect(beside.point.y == 40)
    #expect(beside.side - 40 <= 50 - KeyRowLayout.dialMargin)
    let tight = KeyRowLayout.dialPlace(over: key(at: 352), row: 400, above: 20)
    #expect(tight.side - 40 <= 20 - KeyRowLayout.dialMargin)
    #expect(tight.side >= 40)
  }
}
