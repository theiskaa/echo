import SwiftUI
import Testing

@testable import EchoUI

struct FoldSideTests {
  @Test("a fold parts a room at both its edges: the top's far corner is past one down it, above one across it")
  func parts() {
    let room = CGSize(width: 900, height: 600)
    let corner = CGPoint(x: 900, y: 0)
    let down = CGRect(x: 430, y: -30, width: 40, height: 700)
    let across = CGRect(x: -30, y: 280, width: 1000, height: 40)
    #expect(FoldSide.part(at: corner, of: room, folds: []) == CGRect(origin: .zero, size: room))
    #expect(FoldSide.part(at: corner, of: room, folds: [down]) == CGRect(x: 470, y: 0, width: 430, height: 600))
    #expect(FoldSide.part(at: corner, of: room, folds: [across]) == CGRect(x: 0, y: 0, width: 900, height: 280))
    // Right on the crease, past it.
    #expect(FoldSide.part(at: CGPoint(x: 450, y: 0), of: room, folds: [down]).minX == 470)
  }
}
