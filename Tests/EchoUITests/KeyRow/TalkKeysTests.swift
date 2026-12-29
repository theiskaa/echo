#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct TalkKeysTests {
    @Test("VoiceOver comes to a talk's three keys while the person talks, and to none of the keys they stand for")
    func spokenKeys() {
      let row = KeyRow(state: PreviewStates.keyRow(talking: PreviewStates.talkWords)) { _ in }
      let spoken = UnseenWindow.spoken(in: row, size: CGSize(width: 386, height: 300))
      #expect(spoken == ["Discard", "Send and Return", "Send"])
    }
  }
#endif
