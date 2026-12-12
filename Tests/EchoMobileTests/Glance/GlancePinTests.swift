import Testing

@testable import EchoMobile

@MainActor
struct GlancePinTests {
  @Test("a launch asks for the Mac opened last by the word recent, and for a paired Mac by its choice id")
  func asks() {
    #expect(GlancePin(arguments: ["glance": "recent"])?.ask == .recent)
    #expect(GlancePin(arguments: ["glance": "key c3R1ZGlv"])?.ask == .mac(choiceID: "key c3R1ZGlv"))
  }

  @Test("a launch with no such argument, or one that isn't words, asks for nothing")
  func asksNothing() {
    #expect(GlancePin(arguments: [:]) == nil)
    #expect(GlancePin(arguments: ["scan": "recent"]) == nil)
    #expect(GlancePin(arguments: ["glance": 1]) == nil)
  }

  @Test("the launch's pin is handed once, so a scene made again in the same launch asks for nothing")
  func handedOnce() {
    let launch = GlancePin.current
    defer { GlancePin.current = launch }
    GlancePin.current = GlancePin(arguments: ["glance": "recent"])
    #expect(GlancePin.current.take()?.ask == .recent)
    #expect(GlancePin.current.take() == nil)
  }
}
