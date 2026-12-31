import CoreGraphics
import EchoWire

/// One finger's stroke on Trackpad mode's pad, as it landed.
nonisolated struct PadStroke {
  /// What it does.
  var does = FingerStroke.pointer(Click.primary)
  /// Whether the drag lock is on for it.
  var locks = false
  /// Where in the window it landed.
  var point: CGPoint?
  /// Whether it landed as the lesson's practice, or just after that was done or skipped, as a finger back too late to
  /// keep dragging and the second of a quick two taps on Skip do: once the lesson ends, what it would still press or
  /// click goes nowhere.
  var isPractice = false
  /// Whether it landed just after a press of Take Control in the pad's place (``KeyRowLayout/settle``), so its tap may
  /// be the second of a quick two on the button, and clicks nothing.
  var settles = false
}
