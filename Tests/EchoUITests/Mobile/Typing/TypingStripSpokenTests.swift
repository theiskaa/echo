#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct TypingStripSpokenTests {
    @Test("VoiceOver reads the ↩ kept keys were sent with once, in the line's own words")
    func returnOnce() {
      var strip = PreviewStates.stripKeys
      strip.attempts = [TypingStripAttempt(id: 0, text: "⇥", returned: "Return was asked for too.", keys: "Tab")]
      let size = CGSize(width: PreviewStates.phoneWidth, height: 400)
      let spoken = UnseenWindow.spoken(in: TypingStrip(state: strip) { _ in }, size: size)
      #expect(spoken.filter { $0 != strip.discard } == [strip.attempts[0].spoken])
    }
  }
#endif
