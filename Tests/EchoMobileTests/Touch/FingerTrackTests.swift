import CoreGraphics
import Testing

@testable import EchoMobile

struct FingerTrackTests {
  @Test("a finger's travel and speed are measured from where it was last, and nothing before it lands")
  func travelAndSpeed() {
    var track = FingerTrack()
    #expect(track.moved(to: CGPoint(x: 5, y: 5), at: .zero) == (.zero, .zero))
    track.began(at: CGPoint(x: 100, y: 100), time: .zero)
    let moved = track.moved(to: CGPoint(x: 130, y: 140), at: .milliseconds(100))
    #expect(moved.travel == CGPoint(x: 30, y: 40))
    #expect(moved.speed == 500)
    #expect(track.last == CGPoint(x: 130, y: 140))
  }
}
