/// How the paired Macs are read for what shows them outside the window, where no window may exist: a seam, the app's
/// own being ``live``.
nonisolated struct GlanceMacs: Sendable {
  /// The paired Macs as kept now, the one opened last first; none when nothing kept can be trusted.
  var read: @Sendable () async -> [GlanceMac]
}
