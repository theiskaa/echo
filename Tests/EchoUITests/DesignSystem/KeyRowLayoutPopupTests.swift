import CoreGraphics
import SwiftUI
import Testing

@testable import EchoUI

struct KeyRowLayoutPopupTests {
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

  @Test("the dial stands over its key at its full size where the window's room above holds it, clear of the thumb")
  func dialOver() {
    let place = KeyRowLayout.dialPlace(over: key(at: 352), row: 400, above: 400)
    #expect(place.side == 40 * KeyRowLayout.dialScale)
    #expect(place.alignment == .bottomTrailing)
    #expect(place.point.y == -KeyRowLayout.dialLift)
  }

  @Test("where the room above is short the dial shrinks to stay inside the window, and beside its key when it can't")
  func dialFits() {
    let short = 40 * KeyRowLayout.dialLeastScale + KeyRowLayout.dialLift + KeyRowLayout.dialMargin + 10
    let smaller = KeyRowLayout.dialPlace(over: key(at: 352), row: 400, above: short)
    #expect(smaller.side < 40 * KeyRowLayout.dialScale)
    #expect(smaller.side + KeyRowLayout.dialLift <= short - KeyRowLayout.dialMargin)
    let beside = KeyRowLayout.dialPlace(over: key(at: 352), row: 400, above: 60)
    #expect(beside.alignment == .bottomTrailing)
    #expect(beside.point.x < 352)
    #expect(beside.point.y == 40)
    #expect(beside.side - 40 <= 60 - KeyRowLayout.dialMargin)
    let tight = KeyRowLayout.dialPlace(over: key(at: 352), row: 400, above: 20)
    #expect(tight.side - 40 <= 20 - KeyRowLayout.dialMargin)
    #expect(tight.side >= 40)
  }
}
