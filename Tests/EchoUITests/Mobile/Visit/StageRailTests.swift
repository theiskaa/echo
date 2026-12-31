#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct StageRailTests {
    @Test("on a sideways phone VoiceOver comes to Take Control once, and hears that touches stay on this device")
    func takeControlOnce() {
      let watching = PreviewStates.watchingBar
      let rail = StageRail(
        bar: PreviewStates.headerOnStage,
        items: nil,
        keys: nil,
        watching: watching,
        side: .leading,
        width: RailLayout.width(key: KeyRowLayout.key),
        height: 390,
        panelWidth: 600,
        filesTop: 310
      ) { _ in }
      let spoken = UnseenWindow.spoken(in: rail, size: CGSize(width: 750, height: 390))
      #expect(spoken.filter { $0.contains(watching.take) } == ["\(watching.take), \(watching.note)"])
    }

    @Test("beside a sideways picture the way out is a button of its own only until the menu is there to hold it")
    func leave() throws {
      var bar = PreviewStates.headerOnStage
      let leave = try #require(bar.leave)
      let controlled = words(of: bar)
      #expect(!controlled.contains(leave))
      bar.controls = nil
      let bare = words(of: bar)
      #expect(bare.contains(leave))
    }

    private func words(of bar: HeaderState) -> [String] {
      let rail = StageRail(
        bar: bar,
        items: nil,
        keys: PreviewStates.keyRow,
        watching: nil,
        side: .leading,
        width: RailLayout.width(key: KeyRowLayout.key),
        height: 390,
        panelWidth: 600,
        filesTop: 310
      ) { _ in }
      return UnseenWindow.spoken(in: rail, size: CGSize(width: 750, height: 390))
    }
  }
#endif
