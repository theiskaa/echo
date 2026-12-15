import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire

@testable import EchoMobile

extension StageInput {
  /// Input over a visit whose messages are kept.
  ///
  /// - Parameters:
  ///   - clipboard: What was copied here; nothing by default.
  ///   - choice: The person's choice of keys.
  ///   - clock: The clock keys repeat by.
  /// - Returns: The input and what it sent.
  static func kept(
    clipboard: MobileClipboard = MobileClipboard(.empty),
    choice: KeyboardChoice = KeyboardChoice(),
    clock: ManualClock = ManualClock()
  ) -> (StageInput, Recorder<InputMessage>) {
    let input = StageInput(clipboard: clipboard, choice: { choice }, clock: clock)
    let sent = Recorder<InputMessage>()
    input.begin(VisitInput(clipboard: clipboard.reader(), send: { sent.record($0) }))
    return (input, sent)
  }

  /// Input over a visit controlling Studio, whose messages are kept.
  ///
  /// - Parameter clock: The clock keys repeat by, and a held Delete waits on.
  /// - Returns: The input and what it sent.
  static func controlling(clock: ManualClock = ManualClock()) -> (StageInput, Recorder<InputMessage>) {
    let (input, sent) = kept(clock: clock)
    input.show(.controlling)
    return (input, sent)
  }

  /// A tap on a key of the row, its lift a tenth of a second after it lands.
  ///
  /// - Parameters:
  ///   - rowKey: The key.
  ///   - time: When it lands.
  func tapRow(_ rowKey: KeyRowKey, at time: Duration = .zero) {
    row(.press(rowKey), at: time)
    row(.lift(rowKey), at: time + .milliseconds(100))
  }

  /// Studio's picture shows in `mode`, in a window that is key in an active scene.
  ///
  /// - Parameter mode: Watching or controlling.
  func show(_ mode: ViewerMode) {
    draw(.studio(mode))
    keyChanged(true, for: self)
    activeChanged(true)
  }
}
