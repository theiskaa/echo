#if os(macOS)
  import Testing

  @testable import EchoUI

  struct MacDevicesStateRowsTests {
    @Test("a Mac paired has a tick on its tile and Paired at its end, and no Pair")
    func paired() {
      let rows = PreviewStates.introductionPaired.rows
      #expect(rows.map(\.tile) == [.done, .plain])
      #expect(rows.map(\.isPaired) == [true, false])
      #expect(rows.map(\.pairs?.id) == [nil, "air"])
    }

    @Test("a spinner turns only on the row that says Echo looks, and that it can't look stands under the Macs")
    func cantLook() {
      #expect(PreviewStates.introductionDevices.rows.map(\.tile) == [.busy])
      let alone = PreviewStates.introductionCantLook
      #expect(alone.rows.map(\.tile) == [.plain])
      let both = PreviewStates.variant(alone) { $0.macs = PreviewStates.introductionFound.macs }
      #expect(both.rows.map(\.title) == ["Studio", "MacBook Air", alone.notice?.line.title])
    }
  }
#endif
