import Testing

@testable import EchoMobile

struct TrackpadLearningTests {
  @Test("a move and a tap before the card could be read don't count, even once it has been")
  func firstSecondsDontCount() {
    var learning = TrackpadLearning()
    learning.room(isTrackpad: true, at: .seconds(10))
    learning.used(moved: true, at: .seconds(11))
    learning.used(tapped: true, at: .seconds(12))
    learning.used(moved: true, at: .seconds(10) + TrackpadLearning.reading)
    #expect(!learning.learned)
    learning.used(tapped: true, at: .seconds(10) + TrackpadLearning.reading)
    #expect(learning.learned)
  }

  @Test("leaving the trackpad starts its reading and its use over")
  func leavingStartsOver() {
    var learning = TrackpadLearning()
    learning.room(isTrackpad: true, at: .zero)
    learning.used(moved: true, at: TrackpadLearning.reading)
    learning.room(isTrackpad: false, at: TrackpadLearning.reading)
    learning.room(isTrackpad: true, at: .seconds(20))
    learning.used(moved: true, tapped: true, at: .seconds(21))
    #expect(!learning.learned)
    learning.used(tapped: true, at: .seconds(20) + TrackpadLearning.reading)
    #expect(!learning.learned)
    learning.used(moved: true, at: .seconds(20) + TrackpadLearning.reading)
    #expect(learning.learned)
  }
}
