import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct StatsColumnsTests {
  private let columns = StatsColumns(gap: 10)

  @Test("columns that fit as wide as each other are, and else none is narrower than it needs")
  func widths() {
    #expect(columns.widths([40, 60], in: 210) == [100, 100])
    #expect(columns.widths([130, 60], in: 210) == [135, 65])
    #expect(columns.widths([130, 90], in: 210) == [130, 90])
  }

  #if os(macOS)
    @Test("asked how wide they would be, columns say as wide as all of them need, so a size too large is passed over")
    func ideal() {
      let row = columns {
        Color.clear
          .frame(width: 130, height: 10)
        Color.clear
          .frame(width: 60, height: 10)
      }
      let size = NSHostingController(rootView: row.fixedSize())
        .sizeThatFits(in: CGSize(width: 1000, height: 1000))
      #expect(size.width == 200)
    }
  #endif
}
