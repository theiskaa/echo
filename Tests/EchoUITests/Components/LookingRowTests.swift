#if os(macOS)
  import AppKit
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct LookingRowTests {
    // The row as it is first drawn: its mark dimmed where it holds still, and not where it swaps.
    private func drawn(moves: Bool = true, underIntroduction: Bool = false) -> Data? {
      let row = LookingRow(title: PreviewStates.panelLooking.lookingTitle, moves: moves)
        .environment(\.isUnderIntroduction, underIntroduction)
      return UnseenWindow.drawings([row], size: CGSize(width: PanelLayout.width, height: ControlLayout.macRow)).first
    }

    @Test(
      "the mark of a look under way holds still under the introduction, where nobody sees it",
      .enabled(if: !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
    )
    func holdsStillUnderTheIntroduction() {
      #expect(drawn(underIntroduction: true) == drawn(moves: false))
      #expect(drawn() != drawn(moves: false))
    }
  }
#endif
