import CoreGraphics
import EchoFront
import EchoLink
import EchoUI
import EchoWire

/// What the stage tells whoever runs its visits: the viewport to ask the picture at, where the zoom stands, the
/// control shortcut, a click, a slide or a key while only watching, a press while something covers the picture, typing
/// that would have cut the person off, a ⌘V that pasted nothing, whether the Mac's focus is wanted, whether the stage
/// is in front, a picture that never drew, files another app drags over the picture and lets go there, and the
/// palette's key while controlling. And what it reads and keeps through them: the zoom of each display, the zoom to
/// type, whether Line was last chosen, and how the person's fingers point.
struct StageEvents {
  /// The picture's viewport, whenever the stage's size for it changes.
  var resized: (Viewport) -> Void
  /// The zoom stands here now, as the person, a kept zoom or typing moved it.
  var zoomed: (ZoomStanding) -> Void
  /// Takes control or gives it back, as the control shortcut does.
  var toggle: () -> Void
  /// A click or a slide on the picture, or a key that writes, while only watching, so Control bounces.
  var watchingInput: () -> Void
  /// ⌘V while only watching, which pastes nothing there: the note says so, and Control bounces.
  var watchingPaste: () -> Void
  /// A press on the picture while something covers it, so the list of Macs over it can go.
  var uncover: () -> Void
  /// A character typed that wasn't sent, as with the modifiers down it would lock the Mac or log out of it.
  var cutOff: (CutOff, Modifiers) -> Void
  /// A ⌘V pasted nothing, since a new copy here couldn't go: why.
  var pasteMissed: (PasteMiss) -> Void
  /// Whether the Mac's focus is wanted, as the stage starts or stops wanting it.
  var focusWanted: (Bool) -> Void
  /// Whether the stage is in front in an active scene, as it comes there or leaves it, watching or controlling: whether
  /// the person can read what is over the picture now.
  var frontChanged: (Bool) -> Void
  /// No picture drew though the Mac was asked for it again, a few times, so the visit says it can't show it.
  var noPicture: () -> Void
  /// Files another app drags are over the picture, or no longer: whether they would go there if let go now.
  var dragging: (Bool) -> Bool
  /// Items another app let go on the picture, at a place across and down the Mac's display.
  var dropped: (_ x: UInt16, _ y: UInt16, _ items: [HandedItem]) -> Void
  /// The palette's key went down while controlling: the command palette opens.
  var palette: () -> Void
  /// A finger slid what a side brings in full screen in to its place, or back out.
  var slid: (StageStand.Side, _ isOut: Bool) -> Void
  /// A finger touched the Mac in full screen, whose sides may go.
  var touched: () -> Void
  /// A pinch in full screen asked for the picture smaller than fills the glass, and let go: the person is done with it.
  var pinchedOut: () -> Void
  /// The zoom kept for a display of the visit's Mac, by its number; nil for none.
  var keptZoom: (UInt32) -> KeptZoom?
  /// Keeps the zoom for a display of the visit's Mac, or forgets it, at Fit.
  var keepZoom: (UInt32, KeptZoom?) -> Void
  /// Keeps the zoom to type for the device as the person pinches another while typing.
  var keepTypingZoom: (CGFloat) -> Void
  /// Whether Line was last chosen for the visit's Mac, read as the keyboard comes.
  var lineKept: () -> Bool
  /// The person's pick of how fingers point on the visit's Mac, if they made one.
  var picked: () -> TouchMode?
  /// How the person chose in Settings that fingers point on a Mac they picked no way for, if they chose.
  var preferred: () -> TouchMode?
  /// How fast Trackpad mode's pointer goes, as the person set it in Settings.
  var trackingSpeed: () -> TrackingSpeed
  /// Whether a drag on Trackpad mode's pad holds after its lift until a tap, as the person chose in Settings.
  var dragLock: () -> Bool
  /// The pad's corner as the person has it: on which side, and whether it was used.
  var padPlaces: () -> PadPlacesState
  /// A place on the pad was used, which it then shows as nearly nothing.
  var usedPlace: (PadPlaces.Place) -> Void

  /// Nothing to tell and nothing kept, before a visit's runner is attached.
  static let none = StageEvents(
    resized: { _ in },
    zoomed: { _ in },
    toggle: {},
    watchingInput: {},
    watchingPaste: {},
    uncover: {},
    cutOff: { _, _ in },
    pasteMissed: { _ in },
    focusWanted: { _ in },
    frontChanged: { _ in },
    noPicture: {},
    dragging: { _ in false },
    dropped: { _, _, _ in },
    palette: {},
    slid: { _, _ in },
    touched: {},
    pinchedOut: {},
    keptZoom: { _ in nil },
    keepZoom: { _, _ in },
    keepTypingZoom: { _ in },
    lineKept: { false },
    picked: { nil },
    preferred: { nil },
    trackingSpeed: { .standard },
    dragLock: { false },
    padPlaces: { PadPlacesState() },
    usedPlace: { _ in }
  )
}
