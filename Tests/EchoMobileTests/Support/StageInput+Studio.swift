import CoreGraphics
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
  ///   - haptics: What plays what the person feels; nothing unless given.
  ///   - playsHaptics: Whether it plays now; never unless given.
  ///   - typesLate: Whether Studio types what came late, as it does unless told.
  ///   - repliesLate: Whether its replies come late now; never unless given.
  /// - Returns: The input and what it sent.
  static func kept(
    clipboard: MobileClipboard = MobileClipboard(.empty),
    choice: KeyboardChoice = KeyboardChoice(),
    clock: ManualClock = ManualClock(),
    haptics: HapticPlayer = .none,
    playsHaptics: @escaping () -> Bool = { false },
    typesLate: Bool = true,
    repliesLate: @escaping () -> Bool = { false }
  ) -> (StageInput, Recorder<InputMessage>) {
    let input = StageInput(
      clipboard: clipboard,
      choice: { choice },
      clock: clock,
      hapticPlayer: haptics,
      playsHaptics: playsHaptics
    )
    let sent = Recorder<InputMessage>()
    input.begin(
      VisitInput(
        clipboard: clipboard.reader(),
        typesLate: { typesLate },
        repliesLate: repliesLate,
        send: { sent.record($0) }
      )
    )
    return (input, sent)
  }

  /// Input over a visit controlling Studio, whose messages are kept.
  ///
  /// - Parameters:
  ///   - trackpad: Switch to Trackpad after control starts.
  ///   - clock: The clock keys repeat by, and a held Delete waits on.
  ///   - haptics: What plays what the person feels; nothing unless given.
  ///   - playsHaptics: Whether it plays now; never unless given.
  ///   - typesLate: Whether Studio types what came late, as it does unless told.
  ///   - repliesLate: Whether its replies come late now; never unless given.
  /// - Returns: The input and what it sent.
  static func controlling(
    trackpad: Bool = false,
    clock: ManualClock = ManualClock(),
    haptics: HapticPlayer = .none,
    playsHaptics: @escaping () -> Bool = { false },
    typesLate: Bool = true,
    repliesLate: @escaping () -> Bool = { false }
  ) -> (StageInput, Recorder<InputMessage>) {
    let (input, sent) = kept(
      clock: clock,
      haptics: haptics,
      playsHaptics: playsHaptics,
      typesLate: typesLate,
      repliesLate: repliesLate
    )
    input.show(.controlling)
    if trackpad {
      input.touchMode = .trackpad
    }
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

  /// Words written in Line, which wait in the strip, Live or Line then as it was.
  ///
  /// - Parameter words: The words.
  func draft(_ words: String) {
    let wasLine = line
    line = true
    type(words)
    line = wasLine
  }

  /// The stage's window stops being the one in front, as a menu's or a sheet's window of its own scene, or another app
  /// beside it, takes the key, while the stage keeps the keys.
  ///
  /// - Parameter picture: The picture's size.
  func leaveFront(in picture: CGSize) {
    keyChanged(true, inFront: false, in: picture, for: self)
  }

  /// The stage's window is the one in front again.
  func comeToFront() {
    keyChanged(true, for: self)
  }
}
