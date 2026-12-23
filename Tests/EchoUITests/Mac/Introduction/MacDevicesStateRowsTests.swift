#if os(macOS)
  import Testing

  @testable import EchoUI

  struct MacDevicesStateRowsTests {
    @Test("the first Mac found takes the looking row's place, and each other row is its own Mac's")
    func firstMacTakesThePlace() {
      let looking = PreviewStates.introductionDevices.rows
      #expect(looking.map(\.tile) == [.busy])
      let found = PreviewStates.introductionFound.rows
      #expect(found.map(\.title) == ["Studio", "MacBook Air"])
      #expect(found.map(\.id) == [looking[0].id, "air"])
    }

    @Test("a Mac paired has a tick on its tile and Paired at its end, and no Pair")
    func paired() {
      let rows = PreviewStates.introductionPaired.rows
      #expect(rows.map(\.tile) == [.done, .plain])
      #expect(rows.map(\.isPaired) == [true, false])
      #expect(rows.map(\.pairs?.id) == [nil, "air"])
    }

    @Test("that Echo can't look stands under the Macs with nothing turning, as no look goes on")
    func cantLook() {
      let alone = PreviewStates.introductionCantLook
      #expect(alone.rows.map(\.tile) == [.plain])
      let both = PreviewStates.variant(alone) { $0.macs = PreviewStates.introductionFound.macs }
      #expect(both.rows.map(\.title) == ["Studio", "MacBook Air", alone.notice?.title])
    }
  }
#endif
