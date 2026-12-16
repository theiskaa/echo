import Testing

@testable import EchoViewer

/// The output a press was made on going away, told by reading the device and the losses counted now, never by the
/// order their notices came in.
struct OutputMarkTests {
  @Test("the device pressed on no longer there is its going, however late or early that was told")
  func deviceGone() {
    let pressed = OutputMark(device: 1)
    #expect(pressed.gone(losses: 0) { $0 != 1 })
    #expect(!pressed.gone(losses: 0) { _ in true })
  }

  @Test("a press on the output that took over isn't silenced by the one before going, nor by a move between two there")
  func newOutputKept() {
    let pressedAfter = OutputMark(device: 2)
    #expect(!pressedAfter.gone(losses: 0) { $0 != 1 })
    let unnamed = OutputMark(device: nil)
    #expect(!unnamed.gone(losses: 0) { _ in false })
  }

  @Test("where an audio session counts losses, only one counted since the press is its going")
  func lossesSince() {
    let pressed = OutputMark(losses: 3)
    #expect(!pressed.gone(losses: 3) { _ in true })
    #expect(pressed.gone(losses: 4) { _ in true })
  }
}
