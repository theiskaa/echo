/// A copy of Echo that started before this one and still runs, as a launch finds it and gives way to it.
struct EarlierCopy {
  /// Which it is, as ``GivingWay`` decides by.
  let seen: GivingWay.Earlier
  /// Brings it forward, as opening Echo again does.
  let bringForward: @MainActor () async -> Void
  /// Returns once it has ended, or once cancelled.
  let ended: @MainActor () async -> Void
}
