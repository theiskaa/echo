#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct AccessibilityHiddenTests {
    @Test("what a view hides from VoiceOver stays hidden in one that is hidden only at times")
    func keepsWhatIsHidden() {
      let row = HStack {
        Image(systemName: "laptopcomputer")
          .accessibilityHidden(true)
        Text("Studio")
      }
      let size = CGSize(width: 200, height: 100)
      #expect(UnseenWindow.spoken(in: row.accessibilityHidden(while: false), size: size) == ["Studio"])
      #expect(UnseenWindow.spoken(in: row.accessibilityHidden(while: true), size: size).isEmpty)
    }
  }
#endif
