/// The trackpad's lesson as it stands, the first time the person controls a Mac in Trackpad mode and again when asked:
/// the gesture its step teaches, which its picture plays, the step's line and a short form of it for a small room,
/// that it is only practice, Skip, and where it is in its steps.
public struct TrackpadLessonState: Equatable, Sendable {
  /// The gesture the step teaches.
  public var gesture: PadGesture
  /// The step's line, "Tap to click".
  public var line: String
  /// The step's line, short, where the whole one has no room: "Tap to click".
  public var short: String
  /// That it is only practice: "Just practice: only pointer moves and typing reach Studio."
  public var note: String
  /// "Skip".
  public var skip: String
  /// Where it is in its steps, as VoiceOver says it: "Step 2 of 5".
  public var progress: String

  /// Creates the state.
  public init(gesture: PadGesture, line: String, short: String, note: String, skip: String, progress: String) {
    self.gesture = gesture
    self.line = line
    self.short = short
    self.note = note
    self.skip = skip
    self.progress = progress
  }

  /// How many steps it has.
  public var steps: Int {
    PadGesture.allCases.count
  }

  /// The step's place among them, from 0.
  public var step: Int {
    gesture.rawValue
  }
}
