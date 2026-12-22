import CoreGraphics
import Foundation

/// The Mac's picture as iOS draws it: the shape it stands in, what the visit shows over it, the control note while it
/// shows, the line at its foot, as the control hint, and how far it rises to keep the place the person works at clear
/// of a keyboard.
public struct MobilePictureState: Equatable, Sendable {
  /// The shown display's size in pixels, of which only the shape counts; nil until the Mac says which display it
  /// shows, and at 100%, where the picture scrolls in it: the picture then has its whole room.
  public var shape: CGSize?
  /// What is drawn over the picture, as on the Mac: a paused picture's dimming and, once the pause has lasted,
  /// Reconnecting.
  public var chrome: ViewerChromeState
  /// Whether the control note shows, as control first begins in a visit.
  public var showsControlNote: Bool
  /// The line at the picture's foot, played as it comes: the control shortcut as a visit's picture first arrives, or
  /// how to switch the Mac's apps; nil while none applies.
  public var hint: ControlHintState?
  /// How far the picture's card rises at Fit, in whole points, so the place the person works at shows above a
  /// keyboard; none with the keys row alone, which the picture's room ends above.
  public var lift: CGFloat
  /// How much of the picture's foot is covered, which the notes and the line stand above: by a keyboard that reaches
  /// it at Fit, and by the keys row too at 100%.
  public var footCover: CGFloat
  /// Whether the picture's room is a trackpad: while the person controls the Mac in Trackpad mode, when a finger
  /// anywhere in it moves the pointer. The room under the picture is then drawn as the deck where it has space for
  /// one (``DeckRule``).
  public var trackpadRoom = false
  /// The trackpad's lesson while it runs and the room is a trackpad, the first time the person controls a Mac in
  /// Trackpad mode and again when they ask; nil otherwise.
  public var lesson: TrackpadLessonState?
  /// What stands in the keys row's place while the person watches a Mac that lets this device control it, with Take
  /// Control; nil while controlling, and for a Mac that only lets this device watch.
  public var watching: WatchingBarState?
  /// The keys row's cards as they stand once the person controls the Mac, by which the row's place is as tall whatever
  /// stands in it.
  public var rowCards = KeyRowCards(left: [], middle: [], right: [])
  /// The pad's corner as the person has it: on which side, and whether it was used.
  public var padPlaces = PadPlacesState()
  /// What the pad says while the drag lock holds its button down with no finger: "Dragging · Tap to drop"; nil
  /// otherwise.
  public var padNote: String?
  /// What the pad says while the link is tried again, once the pause has lasted; nil otherwise. Where no pad has room
  /// for it the chip over the picture says so instead.
  public var search: PadSearchState?
  /// How tall the picture shows on the stage while zoomed past Fit, where that is shorter than its room, as the stage
  /// keeps a short zoomed picture at the room's top; nil at Fit.
  public var shownHeight: CGFloat?
  /// While zoomed past Fit with the room a trackpad that has a pad at Fit, how far, by which the pad under the
  /// picture shrinks and the picture's room above it grows (``PadRoom``); nil otherwise, when a zoom past Fit gives the
  /// picture the whole room.
  public var zoomedPad: ZoomedPad?
  /// Whether a zoom past Fit moves the picture now, by fingers or as it settles: the stage then shows it ahead of the
  /// zoom the window lays out, so beside the rail the picture's room waits for the zoom to rest before it runs to the
  /// page's edge.
  public var zoomMoves = false

  /// The display's shape the picture's room is laid out by: ``shape`` at Fit, and zoomed past it while the trackpad
  /// stays under the picture, the shape it had at Fit (``ZoomedPad``), so the room asks whether a deck stands under the
  /// picture alike at Fit and past it; nil otherwise.
  public var roomShape: CGSize? {
    shape ?? zoomedPad?.display
  }

  /// Creates the state.
  public init(
    shape: CGSize?,
    chrome: ViewerChromeState,
    showsControlNote: Bool = false,
    hint: ControlHintState? = nil,
    lift: CGFloat = 0,
    footCover: CGFloat = 0
  ) {
    self.shape = shape
    self.chrome = chrome
    self.showsControlNote = showsControlNote
    self.hint = hint
    self.lift = lift
    self.footCover = footCover
  }
}
