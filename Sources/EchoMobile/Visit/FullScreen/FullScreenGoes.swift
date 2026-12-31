/// When what a side brought in full screen goes away, as the person chose it in Settings › Full Screen, in the order
/// Settings lists them. Kept by its word.
nonisolated enum FullScreenGoes: String, CaseIterable, Sendable {
  /// As a finger touches the Mac.
  case touch
  /// Once nothing on it is used for a while.
  case rest
  /// Only as the person slides it back.
  case slide
}
