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

    @Test("a scroll's last picture shown coarse before it stopped goes sharp with the first sharp one shown after")
    func sharpWithNothingCoarseAfter() {
      let millisecond: UInt64 = 1_000_000
      let shown = [(90, 30), (430, 22), (1_500, 18)].map { at, qp in
        BenchLedger.Shown(
          generation: 1,
          frame: UInt32(at),
          qp: UInt8(qp),
          sharpening: qp < 30,
          key: false,
          presented: UInt64(at) * millisecond
        )
      }
      let outcome = BenchOutcome(
        encoded: [:],
        shown: shown,
        keysSent: [],
        keysPosted: [],
        asks: [],
        askedOrigins: [],
        phases: [(.scroll, 0), (.still, 100 * millisecond)],
        encoders: 1,
        end: 3_000 * millisecond
      )
      #expect(outcome.sharpAfterScroll.map(\.after) == [330])
    }
  }
#endif
