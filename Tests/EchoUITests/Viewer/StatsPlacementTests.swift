import CoreGraphics
import Testing

@testable import EchoUI

struct StatsPlacementTests {
  @Test("the stats card stands where it always has wherever it fits whole there")
  func standsAsEver() {
    #expect(StatsPlacement.stand(ideal: 218, in: 600) == (ViewerLayout.statsTop, 218))
    #expect(StatsPlacement.stand(ideal: 218, in: ViewerLayout.statsTop + 218) == (ViewerLayout.statsTop, 218))
  }

  @Test("in a shorter picture the card rises before its rows close up")
  func risesFirst() {
    #expect(StatsPlacement.stand(ideal: 218, in: 240) == (22, 218))
    #expect(StatsPlacement.stand(ideal: 218, in: 200) == (ViewerLayout.statsTrailing, 188))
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
