import EchoUI
import Testing

@testable import EchoMobile

struct KeyRowWatchingTests {
  @Test("as the person watches, a key tapped or chosen with VoiceOver asks for the tip and sends nothing")
  func tapAsksForTheTip() {
    #expect(KeyRowWatching.answer(.lift(.escape)) == .watchingPress(.escape))
    #expect(KeyRowWatching.answer(.activate(.up)) == .watchingPress(.up))
    #expect(KeyRowWatching.answer(.press(.escape)) == nil)
    #expect(KeyRowWatching.answer(.landed(.tab)) == nil)
    #expect(KeyRowWatching.answer(.cancel(.tab)) == nil)
    #expect(KeyRowWatching.answer(.slide(.zero)) == nil)
    #expect(KeyRowWatching.answer(.showCommands) == nil)
  }

  @Test("as the person watches, Actions, the tip's buttons and the row's layout go on as ever")
  func actionsGoesOn() {
    for event in [KeyRowEvent.press(.palette), .lift(.palette), .activate(.palette), .takeControl, .nudged(slid: true)]
    {
      #expect(KeyRowWatching.answer(event) == event)
    }
  }
}
