import EchoModel
import EchoViewer
import Testing

@testable import EchoFront

struct PaletteStandingTests {
  @Test("a controlled picture paused as its link went silent stands as reconnecting, though the session is still in")
  func silentIsReconnecting() {
    var watching = Watching.sample()
    watching.silent = true
    let phase = VisitPhase.connected(watching)
    let chrome = ChromeFacts.chrome(phase) { $0.mode = .controlling }
    #expect(PaletteStanding.of(phase, chrome: chrome) == .reconnecting)
  }

  @Test("a session let in whose picture hasn't drawn yet waits for it, whatever was chosen, and not to be let in")
  func undrawnIsNoPicture() {
    let phase = VisitPhase.connected(Watching.sample(drawn: false))
    let chrome = ChromeFacts.chrome(phase) { $0.mode = .controlling }
    #expect(PaletteStanding.of(phase, chrome: chrome) == .noPicture)
  }

  @Test("a live picture stands as controlled only while input reaches the Mac, and as watched otherwise")
  func liveFollowsTheInput() {
    let phase = VisitPhase.connected(Watching.sample())
    let controlled = ChromeFacts.chrome(phase) { $0.mode = .controlling }
    let watched = ChromeFacts.chrome(phase)
    #expect(PaletteStanding.of(phase, chrome: controlled) == .controlling)
    #expect(PaletteStanding.of(phase, chrome: watched) == .watching)
    #expect(PaletteStanding.of(.ended(.stopped), chrome: watched) == nil)
  }
}
