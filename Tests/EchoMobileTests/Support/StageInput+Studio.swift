import EchoFront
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

  /// Studio's picture shows in `mode`, in a window that is key in an active scene.
  ///
  /// - Parameter mode: Watching or controlling.
  func show(_ mode: ViewerMode) {
    draw(.studio(mode))
    keyChanged(true)
    activeChanged(true)
  }
}
