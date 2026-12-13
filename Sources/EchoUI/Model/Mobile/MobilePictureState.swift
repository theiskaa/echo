import SwiftUI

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
  /// Counts the lesson's steps passed: each new one is felt as a success.
  public var lessonSteps = 0
  /// What stands under the picture while the person watches a Mac that lets this device control it, with Take
  /// Control; nil while controlling, and for a Mac that only lets this device watch.
  public var watching: WatchingCardState?
  /// Counts the taps that clicked on the trackpad: each new one dips the pad under the picture.
  public var padPresses = 0
  /// The pad's corner and strip as the person has them: on which side, and which were used.
  public var padPlaces = PadPlacesState()
  /// Counts the person's own switches between watching and controlling: each new one is felt.
  public var switches = 0
  /// How tall the picture shows on the stage while zoomed past Fit, where that is shorter than its room, as the stage
  /// keeps a short zoomed picture at the room's top; nil at Fit.
  public var shownHeight: CGFloat?
  /// While zoomed past Fit with the room a trackpad that has a pad at Fit, how far, by which the pad under the
  /// picture shrinks and the picture's room above it grows (``PadRoom``); nil otherwise, when a zoom past Fit gives the
  /// picture the whole room.
  public var zoomedPad: ZoomedPad?
  /// Whether a zoom past Fit moves the picture now, by fingers or as it settles: the stage then shows it in the whole
  /// room, ahead of the zoom the window lays out, so the room under the picture at Fit is no deck (``DeckRule``) and
  /// the watching card stands as its pill.
  public var zoomMoves = false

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

  /// Whether a switch between watching and controlling is felt, as the count of the person's switches goes from `old`
  /// to `new`: only as it grows, never as a visit opens, nor as another visit takes its place and counts from none.
  ///
  /// - Parameters:
  ///   - old: The count before; nil with no picture.
  ///   - new: The count now; nil with no picture.
  /// - Returns: Whether it is felt.
  public static func switchFelt(from old: Int?, to new: Int?) -> Bool {
    guard let old, let new else {
      return false
    }
    return new > old
  }
}
