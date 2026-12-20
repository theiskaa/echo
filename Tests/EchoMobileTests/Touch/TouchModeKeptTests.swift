import Testing

@testable import EchoMobile

struct TouchModeKeptTests {
  @Test("Pointing in Settings reads as Trackpad while nothing is kept, and for a value this version doesn't know")
  func trackpadFirst() {
    #expect(TouchMode.preferred(kept: nil) == .trackpad)
    #expect(TouchMode.preferred(kept: "pen") == .trackpad)
  }

  @Test("Touch and Trackpad kept before Automatically had a name stay as they were, and each choice reads back")
  func keptStays() {
    #expect(TouchMode.preferred(kept: "touch") == .touch)
    #expect(TouchMode.preferred(kept: "trackpad") == .trackpad)
    for choice in [TouchMode.trackpad, .touch, nil] {
      #expect(TouchMode.preferred(kept: TouchMode.kept(choice)) == choice)
    }
  }
}
