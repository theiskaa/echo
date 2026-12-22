import SwiftUI
import Testing

@testable import EchoUI

struct FlowLayoutTests {
  private let key = CGSize(width: 44, height: 44)

  @Test("keys stand side by side while they fit, and the next begins a new line under them")
  func wraps() {
    let origins = FlowLayout.origins(of: Array(repeating: key, count: 5), in: 200, spacing: 8)
    #expect(origins.map(\.x) == [0, 52, 104, 156, 0])
    #expect(origins.map(\.y) == [0, 0, 0, 0, 52])
  }

  @Test("a line is as tall as its tallest, and one wider than the room stands alone on a line of its own")
  func unevenSizes() {
    let wide = CGSize(width: 300, height: 20)
    let tall = CGSize(width: 44, height: 60)
    let origins = FlowLayout.origins(of: [key, tall, wide, key], in: 200, spacing: 8)
    #expect(origins == [.zero, CGPoint(x: 52, y: 0), CGPoint(x: 0, y: 68), CGPoint(x: 0, y: 96)])
  }
}
