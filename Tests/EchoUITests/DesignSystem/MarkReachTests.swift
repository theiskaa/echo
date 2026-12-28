import SwiftUI
import Testing

@testable import EchoUI

struct MarkReachTests {
  @Test("a tap between the sound's mark and the saving one is one mark's alone, and each takes as wide a touch as ever")
  func apart() {
    let sound = ViewerLayout.markReach(beside: .trailing)
    let saving = ViewerLayout.markReach(beside: .leading)
    #expect(sound.trailing + saving.leading <= ViewerLayout.soundMarkGap + ViewerLayout.savingMarkGap)
    #expect(sound.leading + sound.trailing == ViewerLayout.soundMarkReach * 2)
    #expect(saving.leading + saving.trailing == ViewerLayout.soundMarkReach * 2)
  }
}
