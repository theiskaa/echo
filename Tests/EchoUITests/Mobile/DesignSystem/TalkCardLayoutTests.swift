import SwiftUI
import Testing

@testable import EchoUI

struct TalkCardLayoutTests {
  // The room an unfolded Duo held sideways leaves the card, and an iPhone 17 Pro held upright.
  private let wide = TalkCardLayout(room: CGSize(width: 900, height: 600), key: 44, line: 25)
  private let phone = TalkCardLayout(room: CGSize(width: 378, height: 760), key: 44, line: 25)

  @Test("the talk's card stands slim in the middle of the foot until the person moves it, no wider than a phone")
  func begins() {
    #expect(wide.frame(TalkPlace()) == CGRect(x: 230, y: 526, width: 440, height: 74))
    #expect(phone.frame(TalkPlace()) == CGRect(x: 0, y: 686, width: 378, height: 74))
  }

  @Test("the talk's card goes with the finger every way, and stays where it lands, all of it in the room")
  func moves() {
    let nudged = TalkCardLayout.Held.moving(CGSize(width: -120, height: -200))
    let frame = wide.frame(TalkPlace(), held: nudged)
    #expect(frame == CGRect(x: 110, y: 326, width: 440, height: 74))
    let left = wide.frame(wide.place(TalkPlace(), letGo: nudged))
    #expect(abs(left.minX - frame.minX) < 0.001 && abs(left.minY - frame.minY) < 0.001)

    let thrown = TalkCardLayout.Held.moving(CGSize(width: 4000, height: -4000))
    #expect(wide.frame(TalkPlace(), held: .moving(CGSize(width: 0, height: 50))).minY == 536)
    #expect(wide.frame(wide.place(TalkPlace(), letGo: thrown)).origin == CGPoint(x: 460, y: 0))
  }

  @Test("pulled at its corner the talk's card grows toward the room's middle, the corner across staying where it is")
  func sizes() {
    for place in [TalkPlace(), TalkPlace(x: 1, y: 0), TalkPlace(x: 0, y: 0), TalkPlace(x: 1, y: 1)] {
      let (rest, grip) = (wide.frame(place), wide.grip(place))
      let pull = CGSize(width: grip.right ? 100 : -100, height: grip.low ? 60 : -60)
      let frame = wide.frame(wide.place(place, letGo: .sizing(pull)))
      #expect(abs(frame.width - rest.width - 100) < 0.001 && abs(frame.height - rest.height - 60) < 0.001)
      #expect(abs((grip.right ? frame.minX - rest.minX : frame.maxX - rest.maxX)) < 0.001)
      #expect(abs((grip.low ? frame.minY - rest.minY : frame.maxY - rest.maxY)) < 0.001)
    }
  }

  @Test("the talk's card flies on as far as it is thrown, and its size ends where the finger left the corner")
  func throwsNoSize() {
    let (gone, thrown) = (CGSize(width: -54, height: -103), CGSize(width: -400, height: -760))
    #expect(TalkCardLayout.letGo(TalkCardLayout.Held.sizing, gone: gone, thrown: thrown) == .sizing(gone))
    #expect(TalkCardLayout.letGo(TalkCardLayout.Held.moving, gone: gone, thrown: thrown) == .moving(thrown))
  }

  @Test("the grip a resize left at a corner stays there however large the talk's card got, and pulls it from there")
  func keepsGrip() {
    var layout = phone
    let grip = phone.grip(TalkPlace())
    let tall = phone.place(TalkPlace(x: 0.5, y: 0.7), letGo: .sizing(CGSize(width: 0, height: -400)))
    #expect(phone.grip(tall) != grip)
    layout.pulled = grip
    let (rest, more) = (layout.frame(tall), layout.frame(tall, held: .sizing(CGSize(width: 0, height: 100))))
    #expect(layout.grip(tall) == grip && more.maxY == rest.maxY && more.height < rest.height)
  }

  @Test("the talk's card never gets too small for its keys and a line, nor larger than the room lets it")
  func sizeEnds() {
    let small = wide.place(TalkPlace(), letGo: .sizing(CGSize(width: -4000, height: 4000)))
    #expect(wide.frame(small).size == CGSize(width: TalkCardLayout.leastWidth, height: 68))
    // Under the finger too, however far it goes.
    let held = CGSize(width: TalkCardLayout.leastWidth - TalkCardLayout.mostGive, height: 68 - TalkCardLayout.mostGive)
    let large = wide.frame(wide.place(TalkPlace(), letGo: .sizing(CGSize(width: 4000, height: -4000))))
    #expect(wide.frame(TalkPlace(), held: .sizing(CGSize(width: -4000, height: 4000))).size == held)
    #expect(large.maxX == 900 && large.height == 600 * TalkCardLayout.mostHeight)
  }

  @Test("a card made large on an unfolded Duo fits the folded one, and is as it was once unfolded again")
  func otherScreen() {
    let place = TalkPlace(x: 1, y: 0.25, width: 700, height: 340)
    let frame = phone.frame(place)
    #expect(frame.width == 378 && frame.minX == 0 && frame.maxY <= 760)
    let moved = phone.place(place, letGo: .moving(CGSize(width: 0, height: 50)))
    #expect(moved.x == 1 && moved.width == 700 && moved.height == 340)
  }

  @Test("half open, the talk's card stands and lands wholly on its middle's side of the fold, down or across")
  func clearOfFold() {
    for fold in [CGRect(x: 430, y: -30, width: 40, height: 700), CGRect(x: -30, y: 280, width: 1000, height: 40)] {
      var half = wide
      half.folds = [fold]
      // Under a finger it may cross.
      let over = CGSize(width: fold.minX > 0 ? 100 : 0, height: fold.minY > 0 ? 230 : 0)
      let crossing = half.frame(TalkPlace(x: 0, y: 0), held: .moving(over))
      #expect(crossing.intersects(fold))
      for place in [TalkPlace(), TalkPlace(x: 0.4, y: 0.4), TalkPlace(x: 0.6, y: 0.6, width: 800, height: 340)] {
        let (flat, frame) = (wide.frame(place), half.frame(place))
        #expect(!frame.intersects(fold))
        #expect((frame.midX < fold.midX) == (flat.midX < fold.midX) || fold.width > fold.height)
        #expect((frame.midY < fold.midY) == (flat.midY < fold.midY) || fold.width < fold.height)
        // Let go past it, it lands on the other side.
        let way = CGSize(width: flat.midX < 450 ? 300 : -300, height: flat.midY < 300 ? 200 : -200)
        let left = half.place(place, letGo: .moving(way))
        let landed = half.frame(left)
        #expect(!landed.intersects(fold) && landed.origin != frame.origin)
      }
    }
  }

  @Test("half open, the grip stands where it has room to be pulled, and never takes the talk's card over the fold")
  func sizeEndsAtFold() {
    let fold = CGRect(x: 430, y: -30, width: 40, height: 700)
    var half = wide
    half.folds = [fold]
    for x in [0, 0.3, 0.7, 1] {
      let place = TalkPlace(x: x, width: 300)
      let pull: CGFloat = half.grip(place).right ? 4000 : -4000
      let pulled = half.place(place, letGo: .sizing(CGSize(width: pull, height: 0)))
      let large = half.frame(pulled)
      #expect(large.width > 300 && !large.intersects(fold))
    }
  }

  @Test("on a tall card the words stand over the keys, each line of them whole, and beside them on a slim one")
  func stacks() {
    #expect(!wide.stacks(in: 74) && wide.lines(in: 74) == 2)
    #expect(!wide.stacks(in: 68) && wide.lines(in: 68) == 1)
    #expect(wide.stacks(in: 180) && wide.lines(in: 180) == 4)
  }
}
