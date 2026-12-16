/// A setup the Mac configured that the viewer is making ready: the ask it answers and its epoch.
struct SoundPreparing: Equatable {
  /// The ask it answers.
  let request: UInt32
  /// Its epoch.
  let epoch: UInt32
}
