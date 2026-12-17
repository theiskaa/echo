import Testing

@testable import EchoViewer

/// The output a press plays on going away, told by reading the device and the losses counted now, never by the order
/// their notices came in.
struct OutputMarkTests {
  @Test("the device pressed on no longer there is its going, however late or early that was told")
  func deviceGone() {
    let pressed = OutputMark.on(1)
    #expect(pressed.gone(losses: 0) { $0.id != 1 })
    #expect(!pressed.gone(losses: 0) { _ in true })
  }

  @Test("a press on the output that took over isn't silenced by the one before going")
  func newOutputKept() {
    let pressedAfter = OutputMark.on(2)
    #expect(!pressedAfter.gone(losses: 0) { $0.id != 1 })
  }

  @Test("an output that couldn't be read as the person pressed never plays, whatever is there now")
  func unknownNeverPlays() {
    let unknown = OutputMark(output: .unknown)
    #expect(unknown.gone(losses: 0) { _ in true })
  }

  @Test("an output that gathers several is gone once one it played through is, though it is still there itself")
  func memberGone() {
    let gathered = OutputMark(output: .device(OutputMark.Device(9, members: [1, 2])))
    let headphonesOut: (OutputMark.Device) -> Bool = { $0.members.isSubset(of: [2]) }
    #expect(gathered.gone(losses: 0, isThere: headphonesOut))
    #expect(!gathered.gone(losses: 0) { _ in true })
  }

  @Test("where an audio session counts losses, only one counted since the press is its going")
  func lossesSince() {
    let pressed = OutputMark(losses: 3)
    #expect(!pressed.gone(losses: 3) { _ in true })
    #expect(pressed.gone(losses: 4) { _ in true })
  }

  @Test("AirPods still there while the Mac moved its sound to its speakers is leaving them, as is any other device")
  func personalLeftForAnother() {
    let airPods = OutputMark.personal(1)
    #expect(airPods.leftPersonal(for: .on(2)))
    #expect(airPods.leftPersonal(for: .personal(2)))
    #expect(airPods.leftPersonal(for: OutputMark(output: .unknown)))
    #expect(airPods.leftPersonal(for: OutputMark()))
  }

  @Test("headphones out of a built-in output that stays, its speakers playing in their place, is leaving them")
  func personalLeftForRoomOnSameDevice() {
    let headphones = OutputMark.personal(1)
    #expect(headphones.leftPersonal(for: .on(1)))
  }

  @Test("the same headphones or AirPods still playing never left, whatever else changed")
  func personalKept() {
    let airPods = OutputMark.personal(1)
    #expect(!airPods.leftPersonal(for: .personal(1)))
  }

  @Test("an output that played into the room never leaves this way, as headphones put in carry the sound on there")
  func roomNeverLeaves() {
    let speakers = OutputMark.on(1)
    #expect(!speakers.leftPersonal(for: .personal(2)))
    #expect(!speakers.leftPersonal(for: .on(2)))
    #expect(!speakers.leftPersonal(for: OutputMark(output: .unknown)))
    let unnamed = OutputMark()
    #expect(!unnamed.leftPersonal(for: .on(2)))
  }
}
