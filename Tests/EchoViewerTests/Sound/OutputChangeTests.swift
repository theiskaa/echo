import Testing

@testable import EchoViewer

struct OutputChangeTests {
  @Test("the device the sound played on going away mutes it, however long since it last went to a new output")
  func goneMutes() {
    #expect(OutputChange.after(deviceGone: true, restarted: nil, now: .seconds(10)) == .end)
    #expect(OutputChange.after(deviceGone: true, restarted: .seconds(1), now: .seconds(10)) == .end)
  }

  @Test("a new output, or the same one in a new format, carries the sound on while the device it played on lives")
  func newOutputPlaysOn() {
    #expect(OutputChange.after(deviceGone: false, restarted: nil, now: .seconds(10)) == .restart)
    #expect(OutputChange.after(deviceGone: false, restarted: .seconds(9), now: .seconds(10)) == .restart)
  }

  @Test("an output that changes again within a second of the last start mutes, so a restless device never loops")
  func restlessMutes() {
    #expect(OutputChange.after(deviceGone: false, restarted: .milliseconds(9_500), now: .seconds(10)) == .end)
  }
}
