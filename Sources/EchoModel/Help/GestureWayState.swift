/// One way of pointing's gestures in Help › Gestures: its name, its gestures in groups, the way to the trackpad's
/// lesson where it has one, and at the end the longer ways and what the glass doesn't do.
public struct GestureWayState: Equatable, Sendable {
  /// "Trackpad" or "Touch", in the choice over the list.
  public var name: String
  /// Its gestures, in the order a person learns them.
  public var groups: [GestureGroupState]
  /// The way to the trackpad's lesson again; nil for a way with no lesson.
  public var lesson: LessonAgainState?
  /// The longer ways, what the glass doesn't do, and the ways round it.
  public var notes: [String]

  /// Creates the way.
  public init(name: String, groups: [GestureGroupState], lesson: LessonAgainState? = nil, notes: [String]) {
    self.name = name
    self.groups = groups
    self.lesson = lesson
    self.notes = notes
  }
}
