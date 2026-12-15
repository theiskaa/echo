#if DEBUG
  import EchoTestSupport
  import Testing

  struct BenchOutcomeTests {
    @Test(
      "the bench's median and 95th percentile take the value of the nearest rank at that share",
      arguments: RankSample.all
    )
    func nearestRank(_ sample: RankSample) {
      let values = sample.values.map(Double.init)
      let p50 = BenchOutcome.nearestRank(values, 0.5)
      let p95 = BenchOutcome.nearestRank(values, 0.95)
      if let nearest = sample.nearest {
        #expect(p50 == Double(nearest.p50))
        #expect(p95 == Double(nearest.p95))
      } else {
        #expect(p50.isNaN && p95.isNaN)
      }
    }
  }
#endif
