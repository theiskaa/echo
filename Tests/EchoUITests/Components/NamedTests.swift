#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct NamedTests {
    @Test("VoiceOver says a symbol button's name once, though the pointer's help says it too")
    func namedOnce() {
      let button = Button {
      } label: {
        Image(systemName: "gearshape")
      }
      let spoken = UnseenWindow.spoken(in: button.named("Settings"), size: CGSize(width: 100, height: 100))
      #expect(spoken == ["Settings"])
    }
  }
#endif
