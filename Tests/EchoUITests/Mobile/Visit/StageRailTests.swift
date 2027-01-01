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
        picture: CGRect(x: 56, y: 0, width: 638, height: 390),
        filesTop: 310
      ) { _ in }
      let spoken = UnseenWindow.spoken(in: rail, size: CGSize(width: 750, height: 390))
      #expect(spoken.filter { $0.contains(watching.take) } == ["\(watching.take), \(watching.note)"])
    }
  }
#endif
