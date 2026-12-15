import CoreGraphics
import EchoFront
import Testing

@testable import EchoMobile

/// One run of the rules that keep the caret in sight and zoom to type, through fixed carets, clicks, keyboards and
/// springs, each value rounded to a thousandth, so a move of the rules that changes any decision shows.
struct CaretReplayTests {
  private func rounded(_ value: CGFloat) -> Double {
    (Double(value) * 1_000).rounded() / 1_000
  }

  private func zoom(_ zoom: StageZoom?) -> Double {
    switch zoom {
    case nil: -2
    case .fit: -1
    case .zoomed(let value): rounded(value)
    }
  }

  @Test("the caret's clearance and the lifted card's margin are 16 points each")
  func clearances() {
    #expect(CaretMove.clearance == 16)
    #expect(KeyboardLift.margin == 16)
  }

  @Test("a caret kept in sight moves what shows to the same places")
  func caretMoves() {
    var taken: [Double] = []
    let shown = CGRect(x: 100, y: 80, width: 600, height: 400)
    let picture = CGSize(width: 2_000, height: 1_200)
    let carets = [
      CGRect(x: 300, y: 200, width: 2, height: 18),
      CGRect(x: 690, y: 200, width: 2, height: 18),
      CGRect(x: 105, y: 470, width: 2, height: 18),
      CGRect(x: 1_400, y: 900, width: 2, height: 18),
      CGRect(x: 20, y: 10, width: 2, height: 18),
      CGRect(x: 1_990, y: 1_190, width: 2, height: 18),
    ]
    for caret in carets {
      for floating in [nil, CGRect(x: 0, y: 100, width: 600, height: 200)] {
        if let moved = CaretMove.shown(keeping: caret, in: shown, picture: picture, clearOf: floating) {
          taken += [rounded(moved.x), rounded(moved.y)]
        } else {
          taken.append(-1)
        }
      }
    }
    #expect(
      taken == [
        -1.0, 100.0, 134.0, 192.0, 80.0, 192.0, 134.0, 5.0, 168.0, 5.0, 154.0, 1201.0, 709.0, 1201.0, 584.0,
        0.0, 0.0, 0.0, 0.0, 1400.0, 800.0, 1400.0, 800.0,
      ]
    )
  }

  @Test("a spring following the caret passes through the same places")
  func spring() {
    var taken: [Double] = []
    var spring = FollowSpring(from: CGPoint(x: 10, y: 20), to: CGPoint(x: 300, y: 140), response: 0.3)
    for step in 0..<40 {
      if step == 3 {
        spring.aim(at: CGPoint(x: 260, y: 200))
      }
      let rests = spring.step(by: 0.05)
      taken += [rounded(spring.position.x), rounded(spring.position.y), rests ? 1 : 0]
    }
    #expect(
      taken == [
        91.663, 53.792, 0.0, 189.493, 94.273, 0.0, 248.097, 118.523, 0.0, 265.917, 147.454, 0.0, 265.619,
        173.154, 0.0, 263.215, 187.629, 0.0, 261.564, 194.624, 0.0, 260.702, 197.75, 0.0, 260.3, 199.083, 0.0,
        260.124, 199.633, 0.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0,
        260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0,
        200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0,
        1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0,
        260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0,
        200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0, 260.0, 200.0, 1.0,
      ]
    )
  }

  @Test("zooming to type and back takes the same zooms and middles")
  func typingZoom() {
    var taken: [Double] = []
    var typing = TypingZoom()
    taken.append(zoom(typing.keyboardCame(over: .fit, middle: nil, fit: 0.4)))
    taken.append(zoom(typing.keyboardCame(over: .fit, middle: CGPoint(x: 0.3, y: 0.4), fit: 0.4)))
    let back = typing.keyboardWent(byPerson: false)
    taken += [zoom(back?.zoom), back?.middle.map { rounded($0.x) } ?? -1]
    var moved = TypingZoom(zoom: 1.5)
    taken.append(zoom(moved.keyboardCame(over: .fit, middle: CGPoint(x: 0.5, y: 0.5), fit: 0.4)))
    moved.personMoved(to: 1.2, fit: 0.4, typing: false)
    taken.append(zoom(moved.keyboardWent(byPerson: true)?.zoom))
    var zoomedIn = TypingZoom()
    taken.append(zoom(zoomedIn.keyboardCame(over: .zoomed(1.2), middle: nil, fit: 0.4)))
    for (up, keyboard, floating) in [(true, 0, false), (false, 300, false), (false, 300, true), (true, 300, false)] {
      taken.append(TypingZoom.roomComing(keyboardUp: up, keyboard: CGFloat(keyboard), floating: floating) ? 1 : 0)
    }
    let caret = CGRect(x: 0.4, y: 0.5, width: 0.01, height: 0.02)
    for (caret, click) in [(caret, nil), (nil, CGPoint(x: 0.7, y: 0.2)), (nil, nil), (caret, CGPoint(x: 0.1, y: 0.1))] {
      let anchor = TypingZoom.anchor(caret: caret, click: click, pointer: CGPoint(x: 0.9, y: 0.9))
      taken += [rounded(anchor.x), rounded(anchor.y)]
    }
    #expect(
      taken == [
        1.0, -2.0, -2.0, -1.0, 1.5, -2.0, -2.0, 1.0, 1.0, 1.0, 0.0, 0.405, 0.51, 0.7, 0.2, 0.9, 0.9, 0.405, 0.51,
      ]
    )
  }

  @Test("a click aims typing and the caret is followed only while typing, as before")
  func aimAndFollow() {
    var taken: [Double] = []
    var aim = ClickAim()
    aim.clicked(CGPoint(x: 0.25, y: 0.75), at: .seconds(1))
    taken.append(aim.place == nil ? 0 : 1)
    aim.typed(at: .seconds(3))
    taken += [aim.place.map { Double($0.x) } ?? -1, aim.place.map { Double($0.y) } ?? -1]
    if let box = aim.box(on: CGSize(width: 1_440, height: 900)) {
      taken += [rounded(box.minX), rounded(box.minY), rounded(box.width), rounded(box.height)]
    }
    taken.append(aim.box(on: nil) == nil ? 0 : 1)
    aim.focusMoved()
    taken.append(aim.place == nil ? 0 : 1)
    var late = ClickAim()
    late.clicked(CGPoint(x: 0.5, y: 0.5), at: .zero)
    late.typed(at: .seconds(11))
    taken.append(late.place == nil ? 0 : 1)
    var follow = CaretFollow()
    taken.append(follow.follows(at: .zero, keyboardUp: true) ? 1 : 0)
    follow.typed(at: .seconds(1))
    for (now, up) in [(Duration.seconds(1), true), (.seconds(2), false), (.seconds(3), true), (.seconds(4), true)] {
      taken.append(follow.follows(at: now, keyboardUp: up) ? 1 : 0)
    }
    follow.handMoved()
    taken.append(follow.follows(at: .seconds(1), keyboardUp: true) ? 1 : 0)
    #expect(
      taken == [
        0.0, 0.25, 0.75, 0.194, 0.732, 0.111, 0.036, 0.0, 0.0, 0.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.0,
      ]
    )
  }
}
