/// A group of gestures in Help › Gestures, named for where they are made: "On the pad".
public struct GestureGroupState: Equatable, Sendable {
  /// One gesture: what the person wants, and what their fingers do for it.
  public struct Row: Equatable, Sendable {
    /// What the person wants: "Right Click".
    public var want: String
    /// What their fingers do: "Tap with two fingers".
    public var fingers: String

    /// Creates the row.
    public init(want: String, fingers: String) {
      self.want = want
      self.fingers = fingers
    }
  }

  /// Where its gestures are made.
  public var title: String
  /// Its gestures.
  public var rows: [Row]

  /// Creates the group.
  public init(title: String, rows: [Row]) {
    self.title = title
    self.rows = rows
  }
}
