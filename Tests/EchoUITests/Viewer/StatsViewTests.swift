#if os(macOS)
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

    @Test("a wide Mac's picture on an upright 375-point phone holds every line of the stats only in two columns")
    func twoColumns() throws {
      let lines = try #require(PreviewStates.mobileSavingStats.picture?.chrome.statsLines)
      let shape = PreviewStates.wideDisplayShape
      let picture = CGSize(width: 359, height: 359 * shape.height / shape.width)
      let room = CGSize(width: picture.width - ViewerLayout.statsTrailing * 2, height: .zero)
      let one = NSHostingController(rootView: StatsView(state: StatsState(lines: lines)))
        .sizeThatFits(in: room)
      let two = NSHostingController(rootView: StatsView(state: StatsState(lines: lines), columns: 2))
        .sizeThatFits(in: room)
      let least = picture.height - ViewerLayout.statsTrailing * 2
      #expect(one.height > least)
      #expect(two.height <= least)
      #expect(two.width <= room.width)
    }

    @Test("in a short picture the stats card's lines close up, so it is no taller than its room")
    func fitsAShortRoom() {
      let card = NSHostingController(rootView: StatsView(state: stats))
      let roomy = card.sizeThatFits(in: CGSize(width: 600, height: 600))
      let short = card.sizeThatFits(in: CGSize(width: 600, height: roomy.height - ViewerLayout.statsTop))
      #expect(short.height <= roomy.height - ViewerLayout.statsTop)
    }
  }
#endif
