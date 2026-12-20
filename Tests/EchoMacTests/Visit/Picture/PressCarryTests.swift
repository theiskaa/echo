import Testing

@testable import EchoMac

struct PressCarryTests {
  // What each move does, in turn.
  private static func moves(_ carry: inout PressCarry<Int, String>, _ moves: [(Int, out: Bool)])
    -> [PressCarry<Int, String>.Step]
  {
    moves.map { carry.moved($0.0, out: $0.out) }
  }

  @Test("a press carried out is told once as it leaves, and an offer then begins the drag at the last move out")
  func offeredWhileOut() {
    var carry = PressCarry<Int, String>()
    carry.pressed(onPicture: true)
    let steps = Self.moves(&carry, [(1, out: false), (2, out: true), (3, out: true)])
    #expect(steps == [.none, .tellOut, .none])
    let begun = carry.offered("files")
    #expect(begun == 3)
    #expect(carry.isDragging)
    let carried = carry.ended()
    #expect(carried)
    #expect(!carry.isDragging)
  }

  @Test("an offer that comes while the press is back over the picture begins the drag as it leaves again")
  func offeredWhileBack() {
    var carry = PressCarry<Int, String>()
    carry.pressed(onPicture: true)
    let left = Self.moves(&carry, [(1, out: true), (2, out: false)])
    let begun = carry.offered("files")
    let again = Self.moves(&carry, [(3, out: false), (4, out: true)])
    #expect(left == [.tellOut, .none])
    #expect(begun == nil)
    #expect(again == [.none, .begin("files", at: 4)])
    #expect(carry.isDragging)
  }

  @Test("back over the picture with no offer yet, leaving again tells the shared Mac again")
  func backWithNothingKept() {
    var carry = PressCarry<Int, String>()
    carry.pressed(onPicture: true)
    let steps = Self.moves(&carry, [(1, out: true), (2, out: false), (3, out: true)])
    let begun = carry.offered("files")
    #expect(steps == [.tellOut, .none, .tellOut])
    #expect(begun == 3)
  }

  @Test("an offer kept for a press is forgotten as the press ends or is interrupted, and never begins a later drag")
  func keptForgottenAtTheEnd() {
    var carry = PressCarry<Int, String>()
    carry.pressed(onPicture: true)
    _ = Self.moves(&carry, [(1, out: true), (2, out: false)])
    let begun = carry.offered("files")
    let carried = carry.ended()
    let after = Self.moves(&carry, [(3, out: true)])
    carry.pressed(onPicture: true)
    let steps = Self.moves(&carry, [(4, out: true)])
    #expect(begun == nil)
    #expect(!carried)
    #expect(after == [.none])
    #expect(steps == [.tellOut])
    #expect(!carry.isDragging)
  }

  @Test("a press off the picture, or never carried out, takes no offer")
  func noOfferUnlessCarried() {
    var carry = PressCarry<Int, String>()
    carry.pressed(onPicture: false)
    let off = Self.moves(&carry, [(1, out: true)])
    let offPicture = carry.offered("files")
    carry.pressed(onPicture: true)
    let unmoved = carry.offered("files")
    let steps = Self.moves(&carry, [(2, out: true)])
    let late = carry.offered("late")
    #expect(off == [.none])
    #expect(offPicture == nil)
    #expect(unmoved == nil)
    #expect(steps == [.tellOut])
    #expect(late == 2)
  }
}
