import EchoFront
import EchoUI
import EchoViewer
import EchoWire
import Testing

@testable import EchoMobile

struct TalkQuietTests {
  private func studio(_ look: SoundButtonState.Look, serial: Int = 1) -> VisitShown {
    var shown = VisitShown.studio(.connected(.studio), choiceID: "studio", serial: serial)
    shown.chrome.sound = SoundButtonState(look: look, label: "", value: "")
    return shown
  }

  @Test("a talk quiets only sound that plays or is about to")
  func quiets() {
    #expect(TalkQuiet(studio(.playing), losses: 0) != nil)
    #expect(TalkQuiet(studio(.starting), losses: 0) != nil)
    #expect(TalkQuiet(studio(.muted), losses: 0) == nil)
    #expect(TalkQuiet(studio(.refused), losses: 0) == nil)
    #expect(TalkQuiet(nil, losses: 0) == nil)
  }

  @Test("the sound comes back on the same visit alone, and never once headphones were taken out meanwhile")
  func returns() throws {
    let quiet = try #require(TalkQuiet(studio(.playing), losses: 3))
    #expect(quiet.returns(to: studio(.muted), losses: 3))
    #expect(!quiet.returns(to: studio(.muted), losses: 4))
    #expect(!quiet.returns(to: studio(.muted, serial: 2), losses: 3))
    #expect(!quiet.returns(to: studio(.unavailable), losses: 3))
    #expect(!quiet.returns(to: nil, losses: 3))
  }
}
