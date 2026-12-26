/// Touch in Settings on iOS: how fingers point on a Mac the person picked no way for, with what the chosen way does,
/// and the Macs with their own;
/// Trackpad mode's own settings, how fast its pointer goes, on which side the pad's corner stands and when a drag on
/// the pad drops; and help, the way to the gestures on the Mac's picture and to the trackpad's lesson again.
public struct MobileTouchSettingsState: Equatable, Sendable {
  /// "Pointing", over the choice.
  public var pointingTitle: String
  /// Trackpad, Touch or Automatically.
  public var pointing: PointingTilesState
  /// Under the choices, in their group: what the chosen one does, or what Automatically picks on this device.
  public var pointingLine: String
  /// The Macs with their own way, which the choice doesn't change, a row each; none where every Mac follows it.
  public var macs: [MacPointingState]
  /// Under the group: that the choice leaves those Macs as they are; with none, that a Mac can have its own way.
  public var pointingFootnote: String
  /// "Trackpad", over Trackpad mode's settings.
  public var trackpadTitle: String
  /// Speed: how fast Trackpad mode's pointer goes.
  public var trackingSpeed: SliderRowState
  /// Left Hand: the switch that stands the pad's corner on its left.
  public var leftHanded: SwitchRowState
  /// Dragging: a drag drops shortly after the lift, or when the person taps.
  public var dragging: MenuRowState
  /// "Help", over the last group.
  public var helpTitle: String
  /// "Gestures", the row that opens the list of gestures.
  public var gestures: String
  /// "Play the Trackpad Lesson", the row that asks for the trackpad's lesson again.
  public var playLesson: String
  /// Under the group: when the lesson plays.
  public var lessonFootnote: String

  /// Creates the page.
  public init(
    pointingTitle: String,
    pointing: PointingTilesState,
    pointingLine: String,
    macs: [MacPointingState] = [],
    pointingFootnote: String,
    trackpadTitle: String,
    trackingSpeed: SliderRowState,
    leftHanded: SwitchRowState,
    dragging: MenuRowState,
    helpTitle: String,
    gestures: String,
    playLesson: String,
    lessonFootnote: String
  ) {
    self.pointingTitle = pointingTitle
    self.pointing = pointing
    self.pointingLine = pointingLine
    self.macs = macs
    self.pointingFootnote = pointingFootnote
    self.trackpadTitle = trackpadTitle
    self.trackingSpeed = trackingSpeed
    self.leftHanded = leftHanded
    self.dragging = dragging
    self.helpTitle = helpTitle
    self.gestures = gestures
    self.playLesson = playLesson
    self.lessonFootnote = lessonFootnote
  }
}
