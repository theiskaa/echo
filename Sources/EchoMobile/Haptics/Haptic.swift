/// What the device plays, by Apple's own names for its haptics: a selection changing; a light, medium, rigid or soft
/// impact; and a task's success, warning or error.
nonisolated enum Haptic: Hashable, CaseIterable {
  /// A choice moving on, as a picker's step.
  case selection
  /// A small thing meeting another, as a key's click.
  case light
  /// A firmer one, as a mode taken.
  case medium
  /// A firm, short one, as a grab.
  case rigid
  /// A cushioned one, as a drop.
  case soft
  /// A task the person started went well.
  case success
  /// It went, but not as asked.
  case warning
  /// It failed.
  case error
}
