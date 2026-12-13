/// Touch in Settings on iOS: how fingers point on a Mac the person picked no way for, how fast Trackpad mode's pointer
/// goes, on which side the pad's corner stands, when a drag on the pad drops, and the way to the gestures on the Mac's
/// picture.
public struct MobileTouchSettingsState: Equatable, Sendable {
  /// "Pointing", over the choice.
  public var pointingTitle: String
  /// Trackpad, Touch or Automatically.
  public var pointing: PointingTilesState
  /// Under it: what each choice does, and that a Mac's own pick wins.
  public var pointingFootnote: String
  /// "Tracking Speed", over its slider.
  public var trackingSpeedTitle: String
  /// How fast Trackpad mode's pointer goes.
  public var trackingSpeed: SliderRowState
  /// Left Hand: the switch that stands the pad's corner on its left.
  public var leftHanded: SwitchRowState
  /// Dragging: a drag drops shortly after the lift, or when the person taps.
  public var dragging: MenuRowState
  /// "Gestures", the row that opens the list of gestures.
  public var gestures: String
  /// The way to the trackpad's lesson again.
  public var lesson: LessonAgainState

  /// Creates the page.
  public init(
    pointingTitle: String,
    pointing: PointingTilesState,
    pointingFootnote: String,
    trackingSpeedTitle: String,
    trackingSpeed: SliderRowState,
    leftHanded: SwitchRowState,
    dragging: MenuRowState,
    gestures: String,
    lesson: LessonAgainState
  ) {
    self.pointingTitle = pointingTitle
    self.pointing = pointing
    self.pointingFootnote = pointingFootnote
    self.trackingSpeedTitle = trackingSpeedTitle
    self.trackingSpeed = trackingSpeed
    self.leftHanded = leftHanded
    self.dragging = dragging
    self.gestures = gestures
    self.lesson = lesson
  }
}
