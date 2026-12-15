import EchoTestSupport
import Testing

@testable import EchoLink

struct UpperRankTests {
  @Test("the value at a percentile has that share of the sorted sample below it", arguments: RankSample.all)
  func shared(_ sample: RankSample) {
    let sorted = sample.values.sorted()
    #expect(UpperRank.value(in: sorted, percent: 50) == sample.upper?.p50)
    #expect(UpperRank.value(in: sorted, percent: 95) == sample.upper?.p95)
  }

  @Test("the 100th percentile is the largest value, and the 0th the smallest")
  func ends() {
    #expect(UpperRank.value(in: [1, 2, 3], percent: 100) == 3)
    #expect(UpperRank.value(in: [1, 2, 3], percent: 0) == 1)
  }
}
