import CoreGraphics
import Testing

@testable import EchoUI

struct StatsPlacementTests {
  @Test("the stats card stands at its top wherever it fits whole there with its inset free below")
  func standsAsEver() {
    let fits = ViewerLayout.statsTop + 218 + ViewerLayout.statsTrailing
    #expect(StatsPlacement.stand(ideal: 218, in: 600) == (ViewerLayout.statsTop, 218))
    #expect(StatsPlacement.stand(ideal: 218, in: fits) == (ViewerLayout.statsTop, 218))
  }

  @Test("the card stands clear under the speaker on a Mac, and on iOS under the zoom map and a files card of two lines")
  func clearOfWhatStandsAbove() {
    let card = CornerCardLayout.inset + CornerCardLayout.stacked + CornerCardLayout.noteGap
    #expect(ViewerLayout.statsTop >= Platform.pick(mac: ViewerLayout.soundFoot, mobile: ZoomHintLook.foot))
    #expect(ViewerLayout.statsTop >= Platform.pick(mac: .zero, mobile: card))
  }

  @Test("the stats keep their place when the side that comes doesn't reach them, and move in past one that does")
  func asideForASide() {
    let side = StatsAside(width: 60, top: 400)
    #expect(StatsPlacement.inset(side, foot: 350) == 0)
    #expect(StatsPlacement.inset(side, foot: 395) == 60)
    #expect(StatsPlacement.inset(nil, foot: 395) == 0)
  }

  @Test("in a short picture the card keeps its top and closes up its rows, never jumping")
  func closesUp() {
    let inset = ViewerLayout.statsTrailing
    let short = StatsPlacement.stand(ideal: 218, in: 260)
    #expect(short.top == ViewerLayout.statsTop)
    #expect(short.height == 260 - ViewerLayout.statsTop - inset)
    var last = StatsPlacement.stand(ideal: 218, in: 400)
    for height in stride(from: CGFloat(399.5), through: 100, by: -0.5) {
      let stand = StatsPlacement.stand(ideal: 218, in: height)
      #expect(stand.top == ViewerLayout.statsTop)
      #expect(abs(stand.height - last.height) <= 0.5)
      last = stand
    }
  }
}
