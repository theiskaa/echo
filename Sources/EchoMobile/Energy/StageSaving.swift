import EchoFront
import Observation

/// What the stage saves now, held where a visit's facts read it: made before the visit, which draws again as it
/// changes, so the bar's mark, its card and the picture's note follow the device.
@Observable
final class StageSaving {
  /// What the visit shows of it.
  var shown: SavingShown

  /// Creates the holder.
  ///
  /// - Parameter shown: What the visit shows at first.
  init(_ shown: SavingShown) {
    self.shown = shown
  }
}
