import SwiftUI
import Testing

@testable import EchoUI

struct KeyTilesLayoutTests {
  private let step = KeyRowLayout.editorTile + KeyRowLayout.editorGap

  @Test("keys stand side by side while a whole one fits, at least one on a line, and the next begins a new line")
  func lines() {
    let origins = { (width: CGFloat?, count: Int) in
      (0..<count)
        .map { KeyTilesLayout.origin(of: $0, in: width) }
    }
    let two = step + KeyRowLayout.editorTile
    let first = CGPoint(x: step, y: .zero)
    let second = CGPoint(x: .zero, y: step)
    #expect(origins(two, 3) == [.zero, first, second])
    #expect(origins(two - 1, 2) == [.zero, second])
    #expect(origins(1, 2) == [.zero, second])
    #expect(origins(nil, 3).allSatisfy { $0.y == .zero })
  }

  @Test("the empty place stands after the keys, wherever the system lays it, and a key from elsewhere takes it")
  func emptyPlace() {
    let places = { KeyTilesLayout.places(isEmpty: $0, own: 2) }
    #expect(places([false, false, true]) == [0, 1, 2])
    #expect(places([false, true, false]) == [0, 2, 1])
    #expect(places([false, true]) == [0, 1])
    #expect(places([false, false, false, true]) == [0, 1, 2, nil])
    #expect(places([false, false, false]) == [0, 1, 2])
  }
}
