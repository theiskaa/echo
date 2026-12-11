import CoreGraphics
import Testing

@testable import EchoUI

struct StatsPlacementTests {
  @Test("the stats card stands where it always has wherever it fits whole there with its inset free below")
  func standsAsEver() {
    let fits = ViewerLayout.statsTop + 218 + ViewerLayout.statsTrailing
    #expect(StatsPlacement.stand(ideal: 218, in: 600) == (ViewerLayout.statsTop, 218))
    #expect(StatsPlacement.stand(ideal: 218, in: fits) == (ViewerLayout.statsTop, 218))
  }

  @Test("in a shorter picture the card rises before its rows close up, its inset always free below it")
  func risesFirst() {
    #expect(StatsPlacement.stand(ideal: 218, in: 260) == (30, 218))
    #expect(StatsPlacement.stand(ideal: 218, in: 200) == (ViewerLayout.statsTrailing, 176))
  }

  @Test("as a picture gets shorter the card never jumps")
  func neverJumps() {
    let step: CGFloat = 0.5
    var last = StatsPlacement.stand(ideal: 218, in: 400)
    for height in stride(from: 400 - step, through: 100, by: -step) {
      let stand = StatsPlacement.stand(ideal: 218, in: height)
      #expect(abs(stand.top - last.top) <= step)
      #expect(abs(stand.height - last.height) <= step)
      last = stand
    }
  }
}
