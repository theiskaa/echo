import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct StatsViewTests {
  private let stats = StatsState(lines: PreviewStates.controlling.statsLines)

  @Test("the stats card is as wide as ever in a roomy picture, and in a narrow one no wider than its room")
  func fitsItsRoom() {
    let card = NSHostingController(rootView: StatsView(state: stats))
    let roomy = card.sizeThatFits(in: CGSize(width: 600, height: 600))
    let narrow = card.sizeThatFits(in: CGSize(width: 140, height: 600))
    #expect(roomy.width == ViewerLayout.statsWidth)
    #expect(narrow.width <= 140)
    #expect(narrow.height > roomy.height)
  }
}
