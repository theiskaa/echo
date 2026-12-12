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

  @Test("where the card may rise, as on the Mac, in a shorter picture it rises before its rows close up")
  func risesFirst() {
    let inset = ViewerLayout.statsTrailing
    #expect(StatsPlacement.stand(ideal: 218, in: 260, rises: true) == (260 - 218 - inset, 218))
    #expect(StatsPlacement.stand(ideal: 218, in: 200, rises: true) == (inset, 200 - inset * 2))
  }

  @Test("as a picture gets shorter the card never jumps")
  func neverJumps() {
    let step: CGFloat = 0.5
    var last = StatsPlacement.stand(ideal: 218, in: 400, rises: true)
    for height in stride(from: 400 - step, through: 100, by: -step) {
      let stand = StatsPlacement.stand(ideal: 218, in: height, rises: true)
      #expect(abs(stand.top - last.top) <= step)
      #expect(abs(stand.height - last.height) <= step)
      last = stand
    }
  }

  @Test("where the card may not rise, it keeps its top in a short picture and closes up its rows, never jumping")
  func staysUnderTheMap() {
    let inset = ViewerLayout.statsTrailing
    let short = StatsPlacement.stand(ideal: 218, in: 260, rises: false)
    #expect(short.top == ViewerLayout.statsTop)
    #expect(short.height == 260 - ViewerLayout.statsTop - inset)
    var last = StatsPlacement.stand(ideal: 218, in: 400, rises: false)
    for height in stride(from: CGFloat(399.5), through: 100, by: -0.5) {
      let stand = StatsPlacement.stand(ideal: 218, in: height, rises: false)
      #expect(stand.top == ViewerLayout.statsTop)
      #expect(abs(stand.height - last.height) <= 0.5)
      last = stand
    }
  }
}
